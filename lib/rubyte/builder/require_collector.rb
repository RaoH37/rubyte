# frozen_string_literal: true

require 'prism'

module Rubyte
  class Builder
    class RequireCollector < Prism::Visitor
      REQUIRE_METHODS = %i[require require_relative].freeze

      Call = Struct.new(:kind, :method_loc, :argument, :path, :base, keyword_init: true)

      def self.call(source, file_path)
        result = Prism.parse(source)
        raise Error, "unable to parse #{file_path}: #{result.errors.first&.message}" if result.failure?

        new.tap { |collector| result.value.accept(collector) }.calls
      end

      attr_reader :calls

      def initialize
        super
        @calls = []
      end

      def visit_call_node(node)
        call = require_call(node) || autoload_call(node)
        @calls << call if call
        super
      end

      private

      def require_call(node)
        return unless node.receiver.nil? && REQUIRE_METHODS.include?(node.name)

        argument = argument_at(node, 0, count: 1)
        default_base = node.name == :require_relative ? :dir : :root
        build_call(:require, node, argument, default_base) if argument
      end

      def autoload_call(node)
        return unless node.name == :autoload

        argument = argument_at(node, 1, count: 2)
        build_call(:autoload, node, argument, :root) if argument
      end

      def argument_at(node, index, count:)
        arguments = node.arguments&.arguments
        arguments[index] if node.block.nil? && arguments&.size == count
      end

      def build_call(kind, node, argument, default_base)
        argument = unwrap(argument)
        path, base = path_of(argument, default_base)
        return unless path

        Call.new(kind: kind, method_loc: node.message_loc, argument: argument, path: path, base: base)
      end

      def unwrap(node)
        while node.is_a?(Prism::ParenthesesNode) && node.body.is_a?(Prism::StatementsNode) &&
              node.body.body.size == 1
          node = node.body.body.first
        end
        node
      end

      def path_of(node, default_base)
        case node
        when Prism::StringNode then [node.unescaped, default_base]
        when Prism::CallNode then file_call_path_of(node)
        end
      end

      def file_call_path_of(node)
        return unless file_constant?(node.receiver)

        arguments = (node.arguments&.arguments || []).map { |argument| unwrap(argument) }
        case node.name
        when :expand_path then expand_path_of(arguments)
        when :join then join_path_of(arguments)
        end
      end

      def expand_path_of(arguments)
        return unless arguments.size == 2 && arguments.first.is_a?(Prism::StringNode)

        base = anchor_of(arguments.last)
        [arguments.first.unescaped, base] if base
      end

      def join_path_of(arguments)
        parts = arguments.drop(1)
        return unless anchor_of(arguments.first) == :dir && parts.any? && parts.all?(Prism::StringNode)

        [File.join(*parts.map(&:unescaped)), :dir]
      end

      def anchor_of(node)
        if node.is_a?(Prism::SourceFileNode)
          :file
        elsif dir_call?(node) || dirname_of_file_call?(node)
          :dir
        end
      end

      def dir_call?(node)
        node.is_a?(Prism::CallNode) && node.name == :__dir__ && node.receiver.nil? && node.arguments.nil?
      end

      def dirname_of_file_call?(node)
        node.is_a?(Prism::CallNode) && node.name == :dirname && file_constant?(node.receiver) &&
          node.arguments&.arguments&.size == 1 && node.arguments.arguments.first.is_a?(Prism::SourceFileNode)
      end

      def file_constant?(node)
        case node
        when Prism::ConstantReadNode then node.name == :File
        when Prism::ConstantPathNode then node.slice == '::File'
        else false
        end
      end
    end
  end
end
