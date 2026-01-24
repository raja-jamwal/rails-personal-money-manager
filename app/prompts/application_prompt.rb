# frozen_string_literal: true

# Base class for all MCP prompts
# Prompts are templates that guide AI clients on how to perform specific tasks
# Following the MCP (Model Context Protocol) specification for prompts
class ApplicationPrompt
  class << self
    attr_accessor :server

    # Define the prompt name
    # @param value [String, nil] The name for this prompt
    # @return [String] The prompt name
    def prompt_name(value = nil)
      @prompt_name = value if value
      @prompt_name || name.underscore.sub(/_prompt$/, "")
    end

    # Define the description for this prompt
    # @param value [String, nil] The description for this prompt
    # @return [String] The description for this prompt
    def description(value = nil)
      @description = value if value
      @description
    end

    # Define arguments for this prompt using a DSL
    # @yield Block to define arguments
    def arguments(&block)
      @arguments_block = block if block_given?
      @arguments_block
    end

    # Get the list of argument definitions
    # @return [Array<Hash>] Array of argument definitions
    def argument_definitions
      return @argument_definitions if @argument_definitions

      @argument_definitions = []
      instance_exec(&@arguments_block) if @arguments_block
      @argument_definitions
    end

    # DSL method to define an argument
    # @param name [Symbol] The argument name
    # @param type [String] The argument type (string, number, boolean)
    # @param description [String] The argument description
    # @param required [Boolean] Whether the argument is required
    def argument(name, type: "string", description: "", required: false)
      @argument_definitions ||= []
      @argument_definitions << {
        name: name.to_s,
        type: type,
        description: description,
        required: required
      }
    end

    # Get the prompt metadata for MCP protocol
    # @return [Hash] Prompt metadata
    def metadata
      {
        name: prompt_name,
        description: description,
        arguments: argument_definitions
      }.compact
    end

    # Render the prompt with the given arguments (class-level convenience method)
    # @param args [Hash] The arguments to render with
    # @return [Hash] The MCP prompt response with messages
    def call(**args)
      new.call(**args)
    end
  end

  # Initialize a new prompt instance
  def initialize
    # Instance initialization if needed
  end

  # Render the prompt - to be implemented by subclasses
  # @param args [Hash] The arguments to render with
  # @return [String] The rendered prompt text
  def render(**args)
    raise NotImplementedError, "Subclasses must implement the render method"
  end

  # Call the prompt and return MCP-formatted response
  # @param args [Hash] The arguments to render with
  # @return [Hash] The MCP prompt response with messages
  def call(**args)
    prompt_text = render(**args)

    {
      messages: [
        {
          role: "user",
          content: {
            type: "text",
            text: prompt_text
          }
        }
      ]
    }
  end

  protected

  # Format amount from paise to rupees string
  def format_amount(paise)
    "INR #{format('%.2f', paise / 100.0)}"
  end
end
