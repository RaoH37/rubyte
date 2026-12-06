# frozen_string_literal: true

module Rubyte
  class Builder
    class NodeBuilder
      REQUIRE_REGEX = %r{(?:\s|\t)*(?<req>require(?:_relative)?)(?:\s+\(|\s+|\()\s*(?:'|")(?<path>[\w./-]+)(?:'|")}
      REQUIRE_RELATIVE_METHOD_NAME = 'require_relative'
      REQUIRE_PACK_METHOD_NAME = 'require_pack'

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
        path.delete_prefix(@abs_path).delete_prefix(File::SEPARATOR)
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

        def build
          children_node_paths = []
          converted_lines = File.read(@path).each_line.map do |line|
            convert_line(line.chomp, children_node_paths)
          end

          @converted_content = converted_lines.join("\n")

          children_node_paths.each do |child_node_path|
            Node.new(@builder, self, child_node_path)
          end
        end

        def convert_line(line, children_node_paths)
          match = line.match(REQUIRE_REGEX)
          return line unless match

          child_path = extract_require_match(match[:req], match[:path])
          return line unless File.file?(child_path)

          children_node_paths << child_path
          rewrite_require(line, match, child_path)
        end

        def rewrite_require(line, match, child_path)
          line[0...match.begin(:req)] +
            REQUIRE_PACK_METHOD_NAME +
            line[match.end(:req)...match.begin(:path)] +
            @builder.relative_path_of(child_path).delete_suffix(RUBY_EXTENSION) +
            line[match.end(:path)..]
        end

        def extract_require_match(r_type, r_path)
          r_path_with_extension = if r_path.end_with?(RUBY_EXTENSION)
                                    r_path
                                  else
                                    "#{r_path}#{RUBY_EXTENSION}"
                                  end

          require_full_path(r_type, r_path_with_extension)
        end

        def require_full_path(r_type, r_path_with_extension)
          base_path = r_type == REQUIRE_RELATIVE_METHOD_NAME ? @dir_path : @builder.abs_path
          File.expand_path(r_path_with_extension, base_path)
        end

        def to_s
          %(#<Rubyte::Builder::NodeBuilder path=#{@path}>)
        end
      end
    end
  end
end
