require 'yaml'
require 'minitest/autorun'

class PolicyTest < Minitest::Test
  def setup
    @write = YAML.load_file(File.join(__dir__, 'gh-aw-caller-write.sts.yaml'))
    @read = YAML.load_file(File.join(__dir__, 'apm-marketplace-read.sts.yaml'))
  end

  def matches?(policy, claims)
    policy.fetch('claim_pattern').all? do |key, pattern|
      value = claims[key]
      value && Regexp.new("\\A(?:#{pattern})\\z").match?(value)
    end
  end

  def claims(workflow)
    {
      'repository_owner_id' => '2510002',
      'repository' => 'DigitalInnovation/example-consumer',
      'ref' => 'refs/heads/main',
      'event_name' => 'workflow_dispatch',
      'job_workflow_ref' => "DigitalInnovation/example-consumer/.github/workflows/#{workflow}@refs/heads/main",
      'environment' => 'gh-aw-finisher-safe-outputs'
    }
  end

  def test_separate_targets_and_permissions
    assert_equal true, @write['caller_repository']
    refute @write.key?('repositories')
    refute @write.key?('repository_ids')
    assert_equal({'contents' => 'write', 'issues' => 'write', 'pull_requests' => 'write'}, @write['permissions'])
    assert_equal [1226358167], @read['repository_ids']
    assert_equal({'contents' => 'read'}, @read['permissions'])
    refute @read.key?('caller_repository')
    [@write, @read].each do |policy|
      assert_equal 'https://token.actions.githubusercontent.com', policy['issuer']
    end
  end

  def test_approved_callers
    assert matches?(@write, claims('pr-finisher.lock.yml'))
    assert matches?(@write, claims('pr-sous-chef.lock.yml'))
    assert matches?(@read, claims('marketplace-refresh.yml'))
  end

  def test_untrusted_callers_denied
    [[@write, 'pr-finisher.lock.yml'], [@read, 'marketplace-refresh.yml']].each do |policy, workflow|
      base = claims(workflow)
      {'repository_owner_id' => '999', 'repository' => 'DigitalInnovation/.github',
       'ref' => 'refs/heads/feature', 'event_name' => 'pull_request_target',
       'job_workflow_ref' => 'DigitalInnovation/example-consumer/.github/workflows/untrusted.yml@refs/heads/main'}.each do |key, value|
        refute matches?(policy, base.merge(key => value)), "must deny #{key}=#{value}"
      end
      refute matches?(policy, base.merge('event_name' => 'pull_request'))
    end
    refute matches?(@write, claims('pr-finisher.lock.yml').reject { |key, _| key == 'environment' })
    refute matches?(@write, claims('pr-finisher.lock.yml').merge('environment' => 'unprotected-name'))
  end
end
