# frozen_string_literal: true

# Service for classifying transactions using Claude Code CLI
# Uses AI to suggest appropriate accounts based on transaction description
class ClassificationService
  PROMPT_PATH = Rails.root.join("app/prompts/classification_prompt.md")

  class ClaudeCodeNotAvailable < StandardError; end
  class ClassificationError < StandardError; end

  class << self
    # Classify a single transaction
    # @param description [String] Transaction description
    # @param amount [Integer] Amount in paise
    # @param merchant [String, nil] Optional merchant name
    # @return [Hash] Classification result with suggestions
    def classify(description:, amount:, merchant: nil)
      ensure_claude_code_available!

      prompt = build_full_prompt(description, amount, merchant)
      result = run_claude_code(prompt)

      parse_classification_response(result)
    rescue ClaudeCodeNotAvailable => e
      {
        success: false,
        error: e.message,
        install_instructions: "Visit https://claude.ai/code to install Claude Code CLI"
      }
    rescue ClassificationError => e
      {
        success: false,
        error: e.message
      }
    end

    # Classify multiple transactions at once
    # @param transactions [Array<Hash>] Array of {description:, amount:, merchant:}
    # @return [Array<Hash>] Array of classification results
    def bulk_classify(transactions)
      transactions.map do |txn|
        result = classify(
          description: txn[:description],
          amount: txn[:amount],
          merchant: txn[:merchant]
        )
        result.merge(original: txn)
      end
    end

    # Check if Claude Code CLI is available
    # @return [Boolean]
    def claude_code_available?
      system("which claude > /dev/null 2>&1")
    end

    private

    def ensure_claude_code_available!
      return if claude_code_available?

      raise ClaudeCodeNotAvailable,
            "Claude Code CLI is not available. Please install it to use classification."
    end

    def run_claude_code(prompt)
      # Create a temporary file for the prompt
      require "tempfile"
      require "open3"

      Tempfile.create(["classification_prompt", ".txt"]) do |file|
        file.write(prompt)
        file.flush

        # Run claude CLI with the prompt file
        # Using --print to get just the response without interactive mode
        stdout, stderr, status = Open3.capture3(
          "claude", "--print", "--no-input",
          stdin_data: prompt
        )

        unless status.success?
          raise ClassificationError, "Claude CLI error: #{stderr}"
        end

        stdout
      end
    end

    def build_full_prompt(description, amount, merchant)
      base_prompt = load_prompt
      formatted_amount = format("%.2f", amount / 100.0)

      <<~PROMPT
        #{base_prompt}

        ## Transaction to Classify
        - Description: #{description}
        - Amount: INR #{formatted_amount}
        #{merchant.present? ? "- Merchant: #{merchant}" : ""}

        Respond with JSON only. No additional text or explanation outside the JSON.
      PROMPT
    end

    def load_prompt
      File.read(PROMPT_PATH)
    end

    def parse_classification_response(result)
      # Extract JSON from response - look for the JSON block
      json_match = result.match(/\{[\s\S]*\}/m)

      unless json_match
        return {
          success: false,
          error: "Could not parse classification response - no JSON found"
        }
      end

      parsed = JSON.parse(json_match[0], symbolize_names: true)

      {
        success: true,
        suggestions: parsed[:suggestions] || [],
        payment_account_suggestion: parsed[:payment_account_suggestion],
        is_income: parsed[:is_income] || false
      }
    rescue JSON::ParserError => e
      {
        success: false,
        error: "Invalid JSON in classification response: #{e.message}"
      }
    end
  end
end
