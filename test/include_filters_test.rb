# frozen_string_literal: true

require 'fileutils'
require 'minitest/autorun'
require 'open3'
require 'tmpdir'

class IncludeFiltersTest < Minitest::Test
  ROOT = File.expand_path('..', __dir__)
  MARKDOWN_FILTER = File.join(ROOT, 'include-markdown.lua')
  CODE_FILTER = File.join(ROOT, 'include-code.lua')

  def setup
    @directory = Dir.mktmpdir('osert-includes-')
  end

  def teardown
    FileUtils.remove_entry(@directory)
  end

  def write(relative_path, contents)
    path = File.join(@directory, relative_path)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, contents)
    path
  end

  def pandoc(input, *filters)
    command = ['pandoc', input, '--to=plain']
    filters.each { |filter| command.concat(['--lua-filter', filter]) }
    Open3.capture3(*command, chdir: @directory)
  end

  def pandoc_native(input, *filters)
    command = ['pandoc', input, '--to=native']
    filters.each { |filter| command.concat(['--lua-filter', filter]) }
    Open3.capture3(*command, chdir: @directory)
  end

  def test_nested_markdown_includes_use_each_chapters_directory
    write('root.md', "[One](chapters/one.md)\n")
    write('chapters/one.md', "# One\n\n[Two](nested/two.md)\n")
    write('chapters/nested/two.md', "# Two\n\nNested include works.\n")

    stdout, stderr, status = pandoc('root.md', MARKDOWN_FILTER)

    assert_predicate status, :success?, stderr
    assert_includes stdout, 'One'
    assert_includes stdout, 'Two'
    assert_includes stdout, 'Nested include works.'
  end

  def test_adjacent_include_links_expand_as_separate_chapters
    write('root.md', <<~MARKDOWN)
      [Assignment 1](chapters/one.md)
      [Assignment 2](chapters/two.md)
      [Assignment 3](chapters/three.md)
    MARKDOWN
    write('chapters/one.md', "First chapter body.\n")
    write('chapters/two.md', "Second chapter body.\n")
    write('chapters/three.md', "Third chapter body.\n")

    stdout, stderr, status = pandoc('root.md', MARKDOWN_FILTER)

    assert_predicate status, :success?, stderr
    assert_includes stdout, 'First chapter body.'
    assert_includes stdout, 'Second chapter body.'
    assert_includes stdout, 'Third chapter body.'
    refute_includes stdout, 'Assignment 1'
  end

  def test_missing_chapter_image_stays_available_to_resource_path
    write('root.md', "[One](chapters/one.md)\n")
    write('chapters/one.md', "![Placeholder](img/placeholder.png)\n")
    write('assets/img/placeholder.png', '')

    stdout, stderr, status = pandoc_native('root.md', MARKDOWN_FILTER)

    assert_predicate status, :success?, stderr
    assert_includes stdout, '( "img/placeholder.png" , "" )'
  end

  def test_existing_chapter_image_is_rebased
    write('root.md', "[One](chapters/one.md)\n")
    write('chapters/one.md', "![Diagram](img/diagram.png)\n")
    write('chapters/img/diagram.png', '')

    stdout, stderr, status = pandoc_native('root.md', MARKDOWN_FILTER)

    assert_predicate status, :success?, stderr
    assert_includes stdout, '( "chapters/img/diagram.png" , "" )'
  end

  def test_code_include_is_relative_to_included_chapter
    write('root.md', "[One](chapters/one.md)\n")
    write('chapters/one.md', "```{.python include=\"code/example.py\"}\n```\n")
    write('chapters/code/example.py', "print('included')\n")

    stdout, stderr, status = pandoc('root.md', MARKDOWN_FILTER, CODE_FILTER)

    assert_predicate status, :success?, stderr
    assert_includes stdout, "print('included')"
  end

  def test_circular_include_fails_clearly
    write('root.md', "[One](one.md)\n")
    write('one.md', "[Root](root.md)\n")

    _stdout, stderr, status = pandoc('root.md', MARKDOWN_FILTER)

    refute_predicate status, :success?
    assert_includes stderr, 'Circular Markdown include:'
  end
end
