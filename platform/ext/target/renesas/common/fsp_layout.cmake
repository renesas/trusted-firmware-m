#-------------------------------------------------------------------------------
# Copyright (c) 2026 Renesas Electronics Corporation. All rights reserved.
#
# SPDX-License-Identifier: BSD-3-Clause
#
# Locating a generated FSP project's layout files.
#
# bsp_linker_info.h and the linker fragments memory_regions.{ld,icf} and fsp_gen.{ld,icf}
# carry the flash and RAM partitioning that every image in the port is placed by. Two
# generators write them to different places:
#
#   RASC in CMake mode   the project root, when it generates, with no compile
#   e2 studio            <project>/Debug/, as a build output
#
# Both are accepted, the root first. The choice is reported at configure time rather than
# taken silently: a Debug/ copy left behind in a converted project, and a root copy in a
# project still built in e2, are different mistakes with the same symptom - an image placed
# at the wrong addresses that links without a complaint.
#-------------------------------------------------------------------------------

# The BSP_PARTITION_* defines of one bsp_linker_info.h, normalised so two copies can be
# compared. The generators differ in indentation and brace style throughout the file, so
# nothing else in it is comparable, and even these lines need their spacing collapsed.
function(_fsp_partition_defs out_var file)
    file(STRINGS "${file}" _lines
         REGEX "^[ \t]*#define[ \t]+BSP_PARTITION_[A-Za-z0-9_]+[ \t]")
    set(_out "")
    foreach(_line IN LISTS _lines)
        string(REGEX REPLACE "[ \t]+" " " _line "${_line}")
        string(STRIP "${_line}" _line)
        list(APPEND _out "${_line}")
    endforeach()
    list(SORT _out)
    set(${out_var} "${_out}" PARENT_SCOPE)
endfunction()

#   out_var : set to the directory that holds the layout files
#   dir     : FSP project root
#   part    : part name for the diagnostics, e.g. RA6M5
function(fsp_layout_dir out_var dir part)
    if(NOT dir)
        message(FATAL_ERROR
            "${part}: no FSP project directory given. Set FSP_BL2_APP_DIR, FSP_S_APP_DIR and "
            "FSP_NS_APP_DIR to the generated projects.")
    endif()
    set(_root_hdr  "${dir}/bsp_linker_info.h")
    set(_debug_hdr "${dir}/Debug/bsp_linker_info.h")

    if(EXISTS "${_root_hdr}" AND EXISTS "${_debug_hdr}")
        _fsp_partition_defs(_root_defs  "${_root_hdr}")
        _fsp_partition_defs(_debug_defs "${_debug_hdr}")
        if(NOT _root_defs STREQUAL _debug_defs)
            message(FATAL_ERROR
                "${part}: ${dir} holds two layouts that disagree.\n"
                "  ${_root_hdr}\n"
                "  ${_debug_hdr}\n"
                "The first is what RASC generated, the second what an e2 build produced. "
                "Delete Debug/ and re-run cmake, or regenerate the project.")
        endif()
        message(STATUS "${part}: layout from ${dir} (a Debug/ copy is present too and agrees)")
        set(${out_var} "${dir}" PARENT_SCOPE)
    elseif(EXISTS "${_root_hdr}")
        message(STATUS "${part}: layout from ${dir} - a generated project root")
        set(${out_var} "${dir}" PARENT_SCOPE)
    elseif(EXISTS "${_debug_hdr}")
        message(STATUS
            "${part}: layout from ${dir}/Debug - an e2 build output, so it is as old as the "
            "last e2 build of that project")
        set(${out_var} "${dir}/Debug" PARENT_SCOPE)
    else()
        message(FATAL_ERROR
            "${part}: no bsp_linker_info.h for ${dir}.\n"
            "It carries the flash layout and nothing else supplies it. A RASC CMake project "
            "writes it to the project root when it generates; an e2 project writes it to "
            "Debug/ when it builds. Generate or build that project once, then re-run cmake.")
    endif()
endfunction()
