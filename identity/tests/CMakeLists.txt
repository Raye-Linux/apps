find_package(Python3 REQUIRED COMPONENTS Interpreter)
add_test(NAME raye-app-identity/identity
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/test_identity.py)
add_test(NAME raye-app-identity/languages
    COMMAND ${Python3_EXECUTABLE} -B ${CMAKE_CURRENT_SOURCE_DIR}/test_languages.py)
add_test(NAME raye-app-identity/desktop-languages
    COMMAND ${Python3_EXECUTABLE} -B ${CMAKE_CURRENT_SOURCE_DIR}/test_desktop_languages.py)
