# frozen_string_literal: true

require 'pathname'
require_relative 'require_collector'

module Rubyte
  class Builder
    class NodeBuilder
      PACK_METHOD_NAMES = { require: 'require_pack', autoload: 'autoload_pack' }.freeze
      PARENT_DIR_NAME = '__parent__'

      attr_reader :nodes, :abs_path

      def initialize(paths, abs_path)
        @abs_path = File.expand_path(abs_path)
        @nodes = []
        @processed_paths = []

        paths.each do |path|
          Node.new(self, nil, File.expand_path(path))
        end
      end

      def <<(node)
        raise Error, 'Only Node can be added' unless node.is_a?(Node)

        @nodes << node unless @nodes.include?(node)
      end

      def relative_path_of(path)
        Pathname.new(path).relative_path_from(@abs_path).each_filename
                .map { |part| part == '..' ? PARENT_DIR_NAME : part }
                .join(File::SEPARATOR)
      end

      def require_base_paths
        @require_base_paths ||= [@abs_path, File.join(@abs_path, 'lib')]
      end

      def processed?(path)
        @processed_paths.include?(path)
      end

      def mark_processed(path)
        @processed_paths << path
      end

      class Node
        include Comparable

        attr_reader :path, :builder, :converted_content

        def initialize(builder, parent, path)
          @builder = builder
          @parent = parent
          @path = path
          @dir_path = File.dirname @path

          return if @builder.processed?(@path)

          @builder.mark_processed(@path)
          @builder << self
          build
        end

        def relative_binary_path
          @relative_binary_path ||= File.join(File.dirname(relative_path), binary_name)
        end

        def binary_name
          File.basename(relative_path, File.extname(relative_path)) << RUBYTE_EXTENSION
        end

        def relative_path
          @relative_path ||= @builder.relative_path_of(@path)
        end

        def <=>(other)
          @path <=> other.path
        end

        def to_s
          %(#<Rubyte::Builder::NodeBuilder path=#{@path}>)
        end

        def build
          source = File.read(@path)
          targets = RequireCollector.call(source, @path).filter_map do |call|
            child_path = target_path(call)
            [call, child_path] if child_path
          end

          @converted_content = apply_edits(source, targets.flat_map { |call, child_path| edits_for(call, child_path) })
          targets.map(&:last).each { |child_path| Node.new(@builder, self, child_path) }
        end

        private

        def target_path(call)
          base_paths(call).map { |base_path| with_ruby_extension(File.expand_path(call.path, base_path)) }
                          .find { |path| File.file?(path) }
        end

        def base_paths(call)
          case call.base
          when :dir then [@dir_path]
          when :file then [@path]
          else @builder.require_base_paths
          end
        end

        def with_ruby_extension(path)
          path.end_with?(RUBY_EXTENSION) ? path : "#{path}#{RUBY_EXTENSION}"
        end

        def edits_for(call, child_path)
          pack_path = @builder.relative_path_of(child_path).delete_suffix(RUBY_EXTENSION)
          [[call.method_loc, PACK_METHOD_NAMES.fetch(call.kind)], argument_edit(call.argument, pack_path)]
        end

        def argument_edit(argument, value)
          if argument.is_a?(Prism::StringNode) && argument.opening_loc && !value.match?(/['"\\#]/)
            [argument.content_loc, value]
          else
            [argument.location, value.inspect]
          end
        end

        def apply_edits(source, edits)
          edits.sort_by { |location, _| -location.start_offset }.each_with_object(source.dup) do |(location, text), out|
            out.bytesplice(location.start_offset, location.length, text)
          end
        end
      end
    end
  end
end
