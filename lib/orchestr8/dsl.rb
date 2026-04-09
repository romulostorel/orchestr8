# frozen_string_literal: true

module Orchestr8
  class DuplicateStepError < StandardError; end
  class UnknownStepError < StandardError; end
  class CircularDependencyError < StandardError; end

  module Dsl
    def self.included(base)
      base.extend(ClassMethods)
    end

    module ClassMethods
      def step_definitions
        @step_definitions ||= {}
      end

      def inherited(subclass)
        super
        subclass.instance_variable_set(:@step_definitions, step_definitions.dup)
      end

      def step(name, job:, after: nil, on_failure: :halt, queue: nil)
        name = name.to_sym
        raise DuplicateStepError, "Step :#{name} is already defined" if step_definitions.key?(name)

        after_deps = normalize_dependencies(after)
        validate_dependencies!(after_deps)
        step_definitions[name] = { job: job, after: after_deps, on_failure: on_failure, queue: queue }
        detect_cycles!
      end

      private

      def normalize_dependencies(after)
        return [] if after.nil?

        Array(after).map(&:to_sym)
      end

      def validate_dependencies!(deps)
        deps.each do |dep_name|
          unless step_definitions.key?(dep_name)
            raise UnknownStepError,
                  "Step :#{dep_name} is not defined. Dependencies must reference previously defined steps."
          end
        end
      end

      def detect_cycles!
        visited = {}
        in_stack = {}
        step_definitions.each_key do |name|
          if detect_cycle_from(name, visited, in_stack)
            raise CircularDependencyError, "Circular dependency detected in workflow definition"
          end
        end
      end

      def detect_cycle_from(name, visited, in_stack)
        return false if visited[name]
        return true if in_stack[name]

        in_stack[name] = true
        step_definitions[name][:after].each do |dep_name|
          return true if detect_cycle_from(dep_name, visited, in_stack)
        end
        in_stack.delete(name)
        visited[name] = true
        false
      end
    end
  end
end
