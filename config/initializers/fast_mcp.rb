# frozen_string_literal: true

# Configure FastMCP for Model Context Protocol integration
# This allows AI clients to interact with the Personal Money Manager via MCP
require 'fast_mcp'

# Extend FastMcp::Server to support prompts
# Prompts are templates that guide AI clients on how to perform specific tasks
module FastMcpPromptExtension
  def initialize(**, &block)
    super
    @prompts = {}
  end

  attr_reader :prompts

  # Register a prompt with the server
  # @param prompt [Class] The prompt class to register
  def register_prompt(prompt)
    @prompts[prompt.prompt_name] = prompt
    @logger.debug("Registered prompt: #{prompt.prompt_name}")
    prompt.server = self
  end

  # Register multiple prompts at once
  # @param prompts [Array<Class>] The prompt classes to register
  def register_prompts(*prompts)
    prompts.each { |prompt| register_prompt(prompt) }
  end

  # Override handle_request to add prompt support
  def handle_request(json_str, headers: {})
    begin
      request = JSON.parse(json_str)
    rescue JSON::ParserError, TypeError
      return super
    end

    method = request['method']
    params = request['params'] || {}
    id = request['id']

    case method
    when 'prompts/list'
      handle_prompts_list(id)
    when 'prompts/get'
      handle_prompts_get(params, id)
    else
      super
    end
  end

  private

  # Handle prompts/list request
  def handle_prompts_list(id)
    prompts_list = @prompts.values.map(&:metadata)

    send_result({ prompts: prompts_list }, id)
  end

  # Handle prompts/get request
  def handle_prompts_get(params, id)
    prompt_name = params['name']
    arguments = params['arguments'] || {}

    return send_error(-32_602, 'Invalid params: missing prompt name', id) unless prompt_name

    prompt = @prompts[prompt_name]
    return send_error(-32_602, "Prompt not found: #{prompt_name}", id) unless prompt

    begin
      # Convert string keys to symbols for Ruby
      symbolized_args = symbolize_keys(arguments)
      result = prompt.call(**symbolized_args)

      send_result(result, id)
    rescue StandardError => e
      @logger.error("Error getting prompt #{prompt_name}: #{e.message}")
      send_error(-32_600, "Error: #{e.message}", id)
    end
  end
end

# Prepend the extension to FastMcp::Server
FastMcp::Server.prepend(FastMcpPromptExtension)

FastMcp.mount_in_rails(
  Rails.application,
  name: 'personal-money-manager',
  version: '1.0.0',
  path_prefix: '/mcp'
) do |server|
  Rails.application.config.after_initialize do
    # Register all tools (descendants of ApplicationTool)
    if defined?(ApplicationTool)
      server.register_tools(*ApplicationTool.descendants)
    end

    # Register all resources (descendants of ApplicationResource)
    if defined?(ApplicationResource)
      server.register_resources(*ApplicationResource.descendants)
    end

    # Register all prompts (descendants of ApplicationPrompt)
    if defined?(ApplicationPrompt)
      server.register_prompts(*ApplicationPrompt.descendants)
    end
  end
end
