# frozen_string_literal: true

module Kernel
  def loaded_packs
    @loaded_packs ||= []
  end

  def require_pack(path)
    Rubyte.logger.debug "require_pack=#{path}"
    path = path.to_path if path.respond_to? :to_path

    resolved_path = resolve_pack_path(path)
    return unless resolved_path

    load_pack(resolved_path)
  end

  def resolve_pack_path(path)
    pack_paths_with_extensions(path).each do |relative_path|
      $LOAD_PATH.each do |load_path|
        candidate = File.expand_path(File.join(load_path, relative_path))
        return candidate if File.exist?(candidate)
      end
    end

    nil
  end

  def load_pack(path)
    return if loaded_packs.include?(path)

    Rubyte.load(path)
    loaded_packs << path
  end

  def pack_paths_with_extensions(path)
    if path.end_with?(*Rubyte.suffixes)
      [path]
    else
      Rubyte.suffixes.map { |s| "#{path}#{s}" }
    end
  end
end
