# frozen_string_literal: true

# Realistic dummy data for checking the Slow Tests List layout (long names, long descriptions, many rows).
# Run: docker exec -it bm-app rails runner db/dummy_slow_tests.rb

job = Job.create!(
  start_time: 45.minutes.ago,
  end_time: Time.now,
  duration: 2700,
  command_and_option: 'e2e -t regression -d pc'
)

repo = 'https://github.com/lifull-dev/homes-test-code/blob/master/'
suite_names = %w[
  rent_detail_inquiry_form
  sale_top_search_by_area_with_many_conditions_and_sort_order
  bunjou_mansion_detail_gallery
  kodate_list_pagination
  member_login_and_favorite_registration_flow
  map_search_cluster_marker_click
  mail_magazine_registration
  inquiry_confirm_with_multiple_bukken_and_campaign_banner
]

suites = suite_names.map do |name|
  TestSuite.create!(
    test_category: 'e2e', service: 'homes', device: 'pc', priority: 'high',
    test_suite_name: name, suite_description: "ダミースイート #{name}",
    github_url: repo, file_path: "services/homes/pc/scenarios/e2e/#{name}.yml"
  )
end

short_desc = '物件詳細ページから問合せフォームを表示する'
long_desc = '賃貸の物件詳細ページで複数の条件を指定して検索し、一覧から物件を選択して詳細ページを開き、' \
            '問合せフォームに必要事項を入力して確認画面まで遷移できること。確認画面で入力内容が正しく表示され、' \
            '戻るボタンで入力画面に戻っても入力値が保持されていること'
long_name = 'inquiry_confirm_with_multiple_bukken_and_campaign_banner_displayed_correctly_after_back_button'

rng = Random.new(42)
count = 0
suites.each_with_index do |suite, si|
  (4 + (si % 3)).times do |ci|
    count += 1
    name = if count % 7 == 0 then long_name
           elsif count % 5 == 0 then "#{suite.test_suite_name}_case_#{ci + 1}_with_long_identifier"
           else "case_#{count}"
           end
    desc = case count % 4
           when 0 then long_desc
           when 1 then short_desc
           when 2 then "Check that case #{count} works for #{suite.test_suite_name}"
           else "#{long_desc}#{long_desc}"
           end
    elapsed = count % 6 == 0 ? rng.rand(5.0..59.0) : rng.rand(60.0..900.0)
    is_error = count % 9 == 0
    tc = TestCase.create!(test_suite_id: suite.id, case_name: name, case_description: desc)
    TestCaseResult.create!(
      test_case_id: tc.id, job_id: job.id, round: 1, elapsed_time: elapsed.round(2), is_error: is_error,
      error_title: (is_error ? 'Selenium::WebDriver::Error::TimeoutError' : nil),
      error_message: (is_error ? 'timed out after 30 seconds waiting for element' : nil)
    )
  end
end

puts "job_id=#{job.id} cases=#{count} -> /test_reports/#{job.id}/round/1"
