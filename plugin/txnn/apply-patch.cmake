# Applies the patch once, however often CMake runs the step.
execute_process(COMMAND git apply --reverse --check "${PATCH}" RESULT_VARIABLE applied ERROR_QUIET OUTPUT_QUIET)
if(NOT applied EQUAL 0)
  execute_process(COMMAND git apply "${PATCH}" COMMAND_ERROR_IS_FATAL ANY)
endif()
