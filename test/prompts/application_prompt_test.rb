# frozen_string_literal: true

require "test_helper"

class ApplicationPromptTest < ActiveSupport::TestCase
  # ============================================
  # Test prompt metadata
  # ============================================

  test "prompt_name returns underscored class name without _prompt suffix by default" do
    # Create an anonymous subclass for testing
    test_class = Class.new(ApplicationPrompt)
    test_class.define_singleton_method(:name) { "TestExamplePrompt" }

    assert_equal "test_example", test_class.prompt_name
  end

  test "prompt_name can be set explicitly" do
    test_class = Class.new(ApplicationPrompt)
    test_class.prompt_name "custom_name"

    assert_equal "custom_name", test_class.prompt_name
  end

  test "description can be set" do
    test_class = Class.new(ApplicationPrompt)
    test_class.description "Test description"

    assert_equal "Test description", test_class.description
  end

  # ============================================
  # Test argument definitions
  # ============================================

  test "arguments can be defined using DSL" do
    test_class = Class.new(ApplicationPrompt)
    test_class.arguments do
      argument :amount, type: "number", description: "Amount in rupees", required: true
      argument :vendor, type: "string", description: "Vendor name", required: false
    end

    args = test_class.argument_definitions

    assert_equal 2, args.size

    assert_equal "amount", args[0][:name]
    assert_equal "number", args[0][:type]
    assert_equal "Amount in rupees", args[0][:description]
    assert args[0][:required]

    assert_equal "vendor", args[1][:name]
    assert_equal "string", args[1][:type]
    assert_equal "Vendor name", args[1][:description]
    assert_not args[1][:required]
  end

  # ============================================
  # Test metadata generation
  # ============================================

  test "metadata returns correct structure" do
    test_class = Class.new(ApplicationPrompt)
    test_class.prompt_name "test_prompt"
    test_class.description "Test description"
    test_class.arguments do
      argument :test_arg, type: "string", description: "Test arg", required: true
    end

    metadata = test_class.metadata

    assert_equal "test_prompt", metadata[:name]
    assert_equal "Test description", metadata[:description]
    assert_equal 1, metadata[:arguments].size
  end

  # ============================================
  # Test render method
  # ============================================

  test "render raises NotImplementedError in base class" do
    prompt = ApplicationPrompt.new

    assert_raises(NotImplementedError) do
      prompt.render
    end
  end

  # ============================================
  # Test call method
  # ============================================

  test "call returns MCP-formatted response with messages" do
    test_class = Class.new(ApplicationPrompt) do
      def render(name:)
        "Hello, #{name}!"
      end
    end

    result = test_class.call(name: "World")

    assert_kind_of Hash, result
    assert_includes result.keys, :messages
    assert_equal 1, result[:messages].size
    assert_equal "user", result[:messages][0][:role]
    assert_equal "text", result[:messages][0][:content][:type]
    assert_equal "Hello, World!", result[:messages][0][:content][:text]
  end
end
