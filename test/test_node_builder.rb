# frozen_string_literal: true

require_relative 'test_helper'

class TestNodeBuilder < Minitest::Test
  def node_builder(*relative_paths)
    paths = relative_paths.map { |path| tmp_path(path) }
    Rubyte::Builder::NodeBuilder.new(paths, @tmp_dir)
  end

  def node_for(builder, relative_path)
    builder.nodes.find { |node| node.relative_path == relative_path }
  end

  def converted(source, extra_files: {})
    write_file('main.rb', source)
    extra_files.each { |path, content| write_file(path, content) }
    node_for(node_builder('main.rb'), 'main.rb').converted_content
  end

  def test_require_relative_is_rewritten_to_require_pack
    content = converted("require_relative 'helper'\n", extra_files: { 'helper.rb' => '' })

    assert_equal "require_pack 'helper'\n", content
  end

  def test_require_relative_with_double_quotes_and_parentheses
    content = converted(%(require_relative("helper")\n), extra_files: { 'helper.rb' => '' })

    assert_equal %(require_pack("helper")\n), content
  end

  def test_require_relative_with_extension
    content = converted("require_relative 'helper.rb'\n", extra_files: { 'helper.rb' => '' })

    assert_equal "require_pack 'helper'\n", content
  end

  def test_require_relative_keeps_indentation
    source = "module Foo\n  require_relative 'helper'\nend\n"
    content = converted(source, extra_files: { 'helper.rb' => '' })

    assert_equal "module Foo\n  require_pack 'helper'\nend\n", content
  end

  def test_require_relative_in_subdirectory_is_relative_to_package_root
    write_file('lib/a/one.rb', "require_relative '../b/two'\n")
    write_file('lib/b/two.rb', '')
    builder = node_builder('lib/a/one.rb')

    assert_equal "require_pack 'lib/b/two'\n", node_for(builder, 'lib/a/one.rb').converted_content
  end

  def test_require_of_local_file_is_rewritten
    content = converted("require 'lib/helper'\n", extra_files: { 'lib/helper.rb' => '' })

    assert_equal "require_pack 'lib/helper'\n", content
  end

  def test_require_with_extension_is_rewritten_without_it
    content = converted("require 'lib/helper.rb'\n", extra_files: { 'lib/helper.rb' => '' })

    assert_equal "require_pack 'lib/helper'\n", content
  end

  def test_require_relative_with_dot_slash_and_dash
    content = converted("require_relative './my-helper'\n", extra_files: { 'my-helper.rb' => '' })

    assert_equal "require_pack 'my-helper'\n", content
  end

  def test_only_require_call_is_rewritten
    source = "require_relative 'helper' # require_relative 'helper'\n"
    content = converted(source, extra_files: { 'helper.rb' => '' })

    assert_equal "require_pack 'helper' # require_relative 'helper'\n", content
  end

  def test_comments_strings_and_similar_method_names_are_not_rewritten
    source = <<~RUBY
      # require_relative 'helper'
      text = "require_relative 'helper'"
      my_require 'helper'
    RUBY

    assert_equal source, converted(source, extra_files: { 'helper.rb' => '' })
  end

  def test_every_require_of_a_line_and_multiline_requires_are_rewritten
    source = "require_relative 'a'; require 'b'\nrequire_relative(\n  'a'\n)\n"
    content = converted(source, extra_files: { 'a.rb' => '', 'b.rb' => '' })

    assert_equal "require_pack 'a'; require_pack 'b'\nrequire_pack(\n  'a'\n)\n", content
  end

  def test_dir_anchored_require_is_rewritten_to_a_literal
    source = "require File.expand_path('lib/a', __dir__)\n"
    content = converted(source, extra_files: { 'lib/a.rb' => '' })

    assert_equal "require_pack \"lib/a\"\n", content
  end

  def test_autoload_is_rewritten_to_autoload_pack
    source = "module Foo\n  autoload :Bar, 'foo/bar'\nend\n"
    content = converted(source, extra_files: { 'foo/bar.rb' => '' })

    assert_equal "module Foo\n  autoload_pack :Bar, 'foo/bar'\nend\n", content
  end

  def test_file_outside_root_is_stored_under_parent_dir
    write_file('shared/util.rb', '')
    write_file('app/main.rb', "require_relative '../shared/util'\n")
    builder = Rubyte::Builder::NodeBuilder.new([tmp_path('app/main.rb')], tmp_path('app'))

    assert_equal "require_pack '__parent__/shared/util'\n", node_for(builder, 'main.rb').converted_content
    assert_equal %w[__parent__/shared/util.rb main.rb], builder.nodes.map(&:relative_path).sort
  end

  def test_same_file_reached_through_different_paths_is_one_node
    write_file('lib/a.rb', "require_relative '../lib/b'\nrequire_relative 'b'\n")
    write_file('lib/b.rb', '')
    builder = node_builder('lib/a.rb')

    assert_equal %w[lib/a.rb lib/b.rb], builder.nodes.map(&:relative_path).sort
  end

  def test_relative_input_paths_are_expanded
    write_file('a.rb', '')
    builder = Dir.chdir(@tmp_dir) { Rubyte::Builder::NodeBuilder.new(['a.rb'], '.') }

    assert_equal ['a.rb'], builder.nodes.map(&:relative_path)
  end

  def test_require_of_external_library_is_kept
    content = converted("require 'json'\nrequire_relative 'missing'\n")

    assert_equal "require 'json'\nrequire_relative 'missing'\n", content
  end

  def test_lines_without_require_are_kept
    source = "class Foo\n  def bar = 1\nend\n"

    assert_equal source, converted(source)
  end

  def test_required_files_become_nodes
    write_file('main.rb', "require_relative 'a'\n")
    write_file('a.rb', "require_relative 'sub/b'\n")
    write_file('sub/b.rb', '')
    builder = node_builder('main.rb')

    assert_equal %w[a.rb main.rb sub/b.rb], builder.nodes.map(&:relative_path).sort
  end

  def test_circular_requires_create_each_node_once
    write_file('ping.rb', "require_relative 'pong'\n")
    write_file('pong.rb', "require_relative 'ping'\n")
    builder = node_builder('ping.rb', 'pong.rb')

    assert_equal %w[ping.rb pong.rb], builder.nodes.map(&:relative_path).sort
  end

  def test_relative_and_binary_paths
    write_file('lib/models/user.rb', '')
    node = node_builder('lib/models/user.rb').nodes.first

    assert_equal 'lib/models/user.rb', node.relative_path
    assert_equal 'user.rbyte', node.binary_name
    assert_equal 'lib/models/user.rbyte', node.relative_binary_path
  end

  def test_only_nodes_can_be_added
    builder = node_builder

    assert_raises(Rubyte::Error) { builder << 'not a node' }
  end

  def test_nodes_are_comparable_by_path
    write_file('a.rb', '')
    write_file('b.rb', '')
    nodes = node_builder('b.rb', 'a.rb').nodes

    assert_equal %w[a.rb b.rb], nodes.sort.map(&:relative_path)
  end
end
