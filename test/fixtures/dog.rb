# frozen_string_literal: true

require_relative 'animal'

class Dog < Animal
  def initialize(name:, age:, breed:)
    super(name:, age:)
    @breed = breed
  end
end
