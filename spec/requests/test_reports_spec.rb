# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'TestReports', type: :request do # rubocop:disable Metrics/BlockLength
  let(:job) { Job.create!(start_time: Time.current, command_and_option: 'bucky run -d pc') }
  let(:test_suite) do
    TestSuite.create!(
      test_category: 'e2e', service: 'service_a', device: 'pc', priority: 'high',
      test_suite_name: 'suite_a', suite_description: 'suite description',
      github_url: 'https://github.com/hoge/fuga/blob/master', file_path: '/suite_a.yml'
    )
  end
  let(:test_case) { TestCase.create!(test_suite: test_suite, case_name: 'case_a', case_description: 'case description') }
  let!(:failed_result) do
    TestCaseResult.create!(
      test_case: test_case, job: job, round: 1, is_error: true, elapsed_time: 1.0,
      error_title: 'error title', error_message: 'error message'
    )
  end
  let(:issue_body) { CGI.escape("## Device\npc\n\n## URL\nhttp://www.example.com/test_reports/#{job.id}/round/1") }

  describe 'POST /test_reports/result/:result_id' do
    it '失敗ケースがあるroundでも、更新後の詳細テーブルが返ること' do
      post "/test_reports/result/#{failed_result.id}",
           params: { job_id: job.id, round: 1, check_status: 1, check_comment: 'checked' }, xhr: true

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('case_a', issue_body)
      expect(failed_result.reload).to have_attributes(check_status: 1, check_comment: 'checked')
    end
  end

  describe 'GET /test_reports/:id' do
    it 'create_issueリンクの本文に、表示中のroundのレポートURLが入ること' do
      get "/test_reports/#{job.id}"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(issue_body)
    end
  end

  describe 'GET /test_reports/:id/round/:round' do
    it '更新フォームの送信先が、更新用のURLになっていること' do
      get "/test_reports/#{job.id}/round/1"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(%(action="/test_reports/result/#{failed_result.id}"))
    end
  end

  describe 'GET /test_reports/:id (JSポーリング)' do
    it '10秒以内に更新があれば、詳細テーブルが返ること' do
      get "/test_reports/#{job.id}", xhr: true

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('case_a', issue_body)
    end

    it '10秒以内に更新がなければ、空のレスポンスが返ること' do
      failed_result.update!(updated_at: 1.minute.ago)

      get "/test_reports/#{job.id}", xhr: true

      expect(response.body).to be_empty
    end
  end
end
