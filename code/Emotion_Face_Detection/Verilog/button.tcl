 

# step1: 斷開舊有 GPIO 連接
puts "🔗 第一步：檢查並斷開介面連接..."
set gpio0_intf_nets [get_bd_intf_nets -of_objects [get_bd_intf_pins axi_gpio_0/GPIO] -quiet]
if {$gpio0_intf_nets != ""} {
    puts "🗑️  斷開 axi_gpio_0/GPIO 介面連接: $gpio0_intf_nets"
    delete_bd_objs $gpio0_intf_nets
}
set gpio1_intf_nets [get_bd_intf_nets -of_objects [get_bd_intf_pins axi_gpio_1/GPIO] -quiet]
if {$gpio1_intf_nets != ""} {
    puts "🗑️  斷開 axi_gpio_1/GPIO 介面連接: $gpio1_intf_nets"
    delete_bd_objs $gpio1_intf_nets
}
puts "✅ 第一步完成\n"

# step2: 設定 GPIO IP 參數
puts "⚙️  第二步：重新配置 GPIO..."
set_property CONFIG.C_GPIO_WIDTH 4 [get_bd_cells axi_gpio_0]
set_property CONFIG.C_ALL_INPUTS 0 [get_bd_cells axi_gpio_0]
set_property CONFIG.C_ALL_OUTPUTS 0 [get_bd_cells axi_gpio_0]
set_property CONFIG.C_INTERRUPT_PRESENT 0 [get_bd_cells axi_gpio_0]
set_property CONFIG.C_IS_DUAL 0 [get_bd_cells axi_gpio_0]
set_property CONFIG.C_GPIO_WIDTH 4 [get_bd_cells axi_gpio_1]
set_property CONFIG.C_ALL_INPUTS 0 [get_bd_cells axi_gpio_1]
set_property CONFIG.C_ALL_OUTPUTS 0 [get_bd_cells axi_gpio_1]
set_property CONFIG.C_INTERRUPT_PRESENT 0 [get_bd_cells axi_gpio_1]
set_property CONFIG.C_IS_DUAL 0 [get_bd_cells axi_gpio_1]
puts "✅ 第二步完成\n"

# step3: 重新生成 Block Design Layout 並顯示 GPIO pin 狀態
puts "🔄 第三步：重新生成布局..."
regenerate_bd_layout
after 2000
set gpio0_pins_new [get_bd_pins axi_gpio_0/gpio* -quiet]
set gpio1_pins_new [get_bd_pins axi_gpio_1/gpio* -quiet]
puts "axi_gpio_0 GPIO 接腳:"
foreach pin $gpio0_pins_new { puts "  - $pin" }
puts "axi_gpio_1 GPIO 接腳:"
foreach pin $gpio1_pins_new { puts "  - $pin" }
set has_gpio0_input [expr {[get_bd_pins axi_gpio_0/gpio_io_i -quiet] != ""}]
set has_gpio0_output [expr {[get_bd_pins axi_gpio_0/gpio_io_o -quiet] != ""}]
set has_gpio1_input [expr {[get_bd_pins axi_gpio_1/gpio_io_i -quiet] != ""}]
set has_gpio1_output [expr {[get_bd_pins axi_gpio_1/gpio_io_o -quiet] != ""}]
puts "📊 接腳可用性檢查: axi_gpio_0/gpio_io_i: $has_gpio0_input, axi_gpio_0/gpio_io_o: $has_gpio0_output, axi_gpio_1/gpio_io_i: $has_gpio1_input, axi_gpio_1/gpio_io_o: $has_gpio1_output"
puts "✅ 第三步完成\n"

# step4: 創建外部 Port
puts "🔗 第四步：創建外部埠..."
if {[get_bd_ports buttons_4bits_tri_i -quiet] == ""} {
    create_bd_port -dir I -from 3 -to 0 buttons_4bits_tri_i
    puts "✅ 創建埠: buttons_4bits_tri_i"
} else {
    puts "⚠️  埠 buttons_4bits_tri_i 已存在"
}
if {[get_bd_ports leds_4bits_tri_o -quiet] == ""} {
    create_bd_port -dir O -from 3 -to 0 leds_4bits_tri_o
    puts "✅ 創建埠: leds_4bits_tri_o"
} else {
    puts "⚠️  埠 leds_4bits_tri_o 已存在"
}
puts "✅ 第四步完成\n"

# step5: 連接外部 Port 到 GPIO
puts "🔗 第五步：連接外部埠到 GPIO..."
if {[get_bd_ports buttons_4bits_tri_i -quiet] != ""} {
    if {[get_bd_pins axi_gpio_0/gpio_io_i -quiet] != ""} {
        set btn_net [get_bd_nets -of_objects [get_bd_ports buttons_4bits_tri_i] -quiet]
        set gpio_net [get_bd_nets -of_objects [get_bd_pins axi_gpio_0/gpio_io_i] -quiet]
        if {$btn_net != "" && $gpio_net != "" && $btn_net == $gpio_net} {
            puts "✅ 按鈕埠和 GPIO 輸入已正確連接"
        } else {
            if {$btn_net != ""} {
                if {$gpio_net != ""} { disconnect_bd_net $gpio_net [get_bd_pins axi_gpio_0/gpio_io_i] }
                connect_bd_net $btn_net [get_bd_pins axi_gpio_0/gpio_io_i]
                puts "✅ 重新連接按鈕埠到 GPIO 輸入"
            } else {
                connect_bd_net [get_bd_ports buttons_4bits_tri_i] [get_bd_pins axi_gpio_0/gpio_io_i]
                puts "✅ 新建按鈕埠連接"
            }
        }
    } else { puts " 找不到 axi_gpio_0/gpio_io_i" }
} else { puts " 找不到 buttons_4bits_tri_i 埠" }
if {[get_bd_ports leds_4bits_tri_o -quiet] != ""} {
    if {[get_bd_pins axi_gpio_1/gpio_io_o -quiet] != ""} {
        set led_net [get_bd_nets -of_objects [get_bd_ports leds_4bits_tri_o] -quiet]
        set gpio_net [get_bd_nets -of_objects [get_bd_pins axi_gpio_1/gpio_io_o] -quiet]
        if {$led_net != "" && $gpio_net != "" && $led_net == $gpio_net} {
            puts "✅ LED 埠和 GPIO 輸出已正確連接"
        } else {
            if {$led_net != ""} {
                if {$gpio_net != ""} { disconnect_bd_net $gpio_net [get_bd_pins axi_gpio_1/gpio_io_o] }
                connect_bd_net $led_net [get_bd_pins axi_gpio_1/gpio_io_o]
                puts "✅ 重新連接 LED 埠到 GPIO 輸出"
            } else {
                connect_bd_net [get_bd_ports leds_4bits_tri_o] [get_bd_pins axi_gpio_1/gpio_io_o]
                puts "✅ 新建 LED 埠連接"
            }
        }
    } else { puts " 找不到 axi_gpio_1/gpio_io_o" }
} else { puts " 找不到 leds_4bits_tri_o 埠" }
puts "✅ 第五步完成\n"

# step6: 創建與設定 xlslice
puts "🔧 第六步：創建並配置 xlslice IP..."
set slice_configs [list [list xlslice_btn1 0 0] [list xlslice_btn2 1 1] [list xlslice_btn3 2 2] [list xlslice_btn4 3 3]]
foreach config $slice_configs {
    set cell_name [lindex $config 0]
    set from_bit [lindex $config 1]
    set to_bit [lindex $config 2]
    if {[get_bd_cells $cell_name -quiet] == ""} {
        create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 $cell_name
        set_property -dict [list CONFIG.DIN_FROM $from_bit CONFIG.DIN_TO $to_bit CONFIG.DOUT_WIDTH 1] [get_bd_cells $cell_name]
        puts "✅ 創建並配置 $cell_name (位元 $from_bit)"
    } else {
        puts "⚠️  IP $cell_name 已存在"
    }
}
puts "✅ 第六步完成\n"

# step7: GUI 手動連接提醒
puts "🖱️  第七步：請在 GUI 中手動連接 xlslice..."
puts "請按照以下步驟在 Vivado GUI 中操作："
puts "1. 找到 axi_gpio_0 的 gpio_io_o 接腳"
puts "2. 用滑鼠拖拽從 gpio_io_o 到 xlslice_btn1/Din"
puts "3. 繼續拖拽從 gpio_io_o 到 xlslice_btn2/Din"
puts "4. 繼續拖拽從 gpio_io_o 到 xlslice_btn3/Din"
puts "5. 繼續拖拽從 gpio_io_o 到 xlslice_btn4/Din"
puts "6. 確認所有連接都顯示為已連接狀態"
puts "完成後，繼續執行第八步\n"

# step8: xlslice 連接到 button_ctrl
puts "🔗 第八步：連接 xlslice 到按鈕控制器..."
set button_connections [list [list xlslice_btn1 btn1] [list xlslice_btn2 btn2] [list xlslice_btn3 btn3] [list xlslice_btn4 btn4]]
set success_count 0
foreach connection $button_connections {
    set slice_name [lindex $connection 0]
    set button_pin [lindex $connection 1]
    set full_button_pin "button_ctrl_0/$button_pin"
    if {[get_bd_cells $slice_name -quiet] != "" && [get_bd_pins $full_button_pin -quiet] != ""} {
        if {[catch {connect_bd_net [get_bd_pins $slice_name/Dout] [get_bd_pins $full_button_pin]} err]} {
            puts " 連接 $slice_name 到 $button_pin 失敗: $err"
        } else {
            puts "✅ 連接 $slice_name 到 $button_pin 成功"
            incr success_count
        }
    } else {
        if {[get_bd_cells $slice_name -quiet] == ""} { puts " 找不到 $slice_name" }
        if {[get_bd_pins $full_button_pin -quiet] == ""} { puts " 找不到 $full_button_pin" }
    }
}
puts "📊 按鈕連接結果: $success_count/4 成功"
puts "✅ 第八步完成\n"

# step9: Button 狀態連接回饋
puts "🔗 第九步：連接按鈕狀態回饋..."
if {[get_bd_pins axi_gpio_1/gpio_io_i -quiet] != "" && [get_bd_pins button_ctrl_0/button_status -quiet] != ""} {
    if {[catch {connect_bd_net [get_bd_pins button_ctrl_0/button_status] [get_bd_pins axi_gpio_1/gpio_io_i]} err]} {
        puts " 連接按鈕狀態失敗: $err"
    } else {
        puts "✅ 連接按鈕狀態成功"
    }
} else {
    if {[get_bd_pins axi_gpio_1/gpio_io_i -quiet] == ""} { puts " 找不到 axi_gpio_1/gpio_io_i" }
    if {[get_bd_pins button_ctrl_0/button_status -quiet] == ""} { puts " 找不到 button_ctrl_0/button_status" }
}
puts "✅ 第九步完成\n"

# step10: 最終設計驗證
puts "🔍 第十步：最終驗證..."
puts "GPIO 接腳狀態："
puts "  axi_gpio_0/gpio_io_i: [expr {[get_bd_pins axi_gpio_0/gpio_io_i -quiet] != ""}]"
puts "  axi_gpio_0/gpio_io_o: [expr {[get_bd_pins axi_gpio_0/gpio_io_o -quiet] != ""}]"
puts "  axi_gpio_1/gpio_io_i: [expr {[get_bd_pins axi_gpio_1/gpio_io_i -quiet] != ""}]"
puts "  axi_gpio_1/gpio_io_o: [expr {[get_bd_pins axi_gpio_1/gpio_io_o -quiet] != ""}]"
set btn_port_connected [expr {[get_bd_nets -of_objects [get_bd_ports buttons_4bits_tri_i] -quiet] != ""}]
set led_port_connected [expr {[get_bd_nets -of_objects [get_bd_ports leds_4bits_tri_o] -quiet] != ""}]
puts "外部埠連接狀態："
puts "  buttons_4bits_tri_i: $btn_port_connected"
puts "  leds_4bits_tri_o: $led_port_connected"
puts "🎉 所有步驟完成！\n"

# step11: 分配地址空間
puts "📍 步驟 11: 分配地址空間..."
assign_bd_address
set addr_segs [get_bd_addr_segs processing_system7_0/Data/*]
puts "📋 已分配的地址段："
foreach seg $addr_segs {
    set name [get_property NAME $seg]
    set offset [get_property OFFSET $seg]
    set range [get_property RANGE $seg]
    puts "  $name: $offset (範圍: $range)"
}
puts "✅ 步驟 11 完成 - 地址分配\n"

# step12: Block Design 驗證與儲存
puts "🔍 步驟 12: 驗證 Block Design..."
if {[catch {validate_bd_design} result]} {
    puts " Block Design 驗證失敗:"
    puts "$result"
    puts "請檢查連接並修正錯誤"
} else {
    puts "✅ Block Design 驗證通過"
}
save_bd_design
puts "✅ 步驟 12 完成 - 設計驗證\n"

# step13: xlslice 位寬修復、自動重新生成 wrapper
puts "🔧 修復步驟 1: 重新配置 xlslice IP 位寬..."
set xlslice_configs [list [list xlslice_btn1 0 0] [list xlslice_btn2 1 1] [list xlslice_btn3 2 2] [list xlslice_btn4 3 3]]
foreach config $xlslice_configs {
    set cell_name [lindex $config 0]
    set from_bit [lindex $config 1]
    set to_bit [lindex $config 2]
    if {[get_bd_cells $cell_name -quiet] != ""} {
        puts "🔧 重新配置 $cell_name..."
        set_property -dict [list CONFIG.DIN_WIDTH {4} CONFIG.DIN_FROM $from_bit CONFIG.DIN_TO $to_bit CONFIG.DOUT_WIDTH {1}] [get_bd_cells $cell_name]
        puts "✅ $cell_name 位寬已修正為 4 位輸入"
    } else {
        puts " 找不到 $cell_name"
    }
}
puts "🔄 修復步驟 2: 重新生成布局..."
regenerate_bd_layout
after 2000
validate_bd_design
save_bd_design
puts "✅ 布局重新生成完成"

puts "📄 修復步驟 3: 手動處理 wrapper 檔案..."
set bd_file [get_files *.bd]
set bd_name [file rootname [file tail $bd_file]]
set wrapper_path "[get_property directory [current_project]]/[current_project].srcs/sources_1/bd/$bd_name/hdl/${bd_name}_wrapper.v"
puts "🔍 預期 wrapper 路徑: $wrapper_path"
if {[file exists $wrapper_path]} {
    puts "✅ 找到 wrapper 檔案: $wrapper_path"
    set current_files [get_files]
    set wrapper_in_project [expr {[lsearch $current_files "*wrapper*"] >= 0}]
    if {!$wrapper_in_project} {
        add_files -norecurse $wrapper_path
        puts "✅ wrapper 已添加到專案"
    } else {
        puts "✅ wrapper 已在專案中"
    }
    set_property top ${bd_name}_wrapper [current_fileset]
    puts "✅ 頂層設定為: ${bd_name}_wrapper"
} else {
    puts " wrapper 檔案不存在，重新生成..."
    make_wrapper -files $bd_file -top -force
    after 1000
    if {[file exists $wrapper_path]} {
        add_files -norecurse $wrapper_path
        set_property top ${bd_name}_wrapper [current_fileset]
        puts "✅ 重新生成 wrapper 成功"
    } else {
        puts " 重新生成失敗，請檢查路徑"
    }
}

puts "🔍 修復步驟 4: 驗證連接位寬..."
set gpio_out_net [get_bd_nets -of_objects [get_bd_pins axi_gpio_0/gpio_io_o] -quiet]
if {$gpio_out_net != ""} {
    puts "📊 GPIO 輸出網路: $gpio_out_net"
    set connected_pins [get_bd_pins -of_objects $gpio_out_net]
    puts "🔗 連接的接腳:"
    foreach pin $connected_pins { puts "  - $pin" }
} else {
    puts " GPIO 輸出網路未找到"
}
puts "📊 xlslice 配置檢查:"
foreach config $xlslice_configs {
    set cell_name [lindex $config 0]
    if {[get_bd_cells $cell_name -quiet] != ""} {
        set din_width [get_property CONFIG.DIN_WIDTH [get_bd_cells $cell_name]]
        set dout_width [get_property CONFIG.DOUT_WIDTH [get_bd_cells $cell_name]]
        set din_from [get_property CONFIG.DIN_FROM [get_bd_cells $cell_name]]
        set din_to [get_property CONFIG.DIN_TO [get_bd_cells $cell_name]]
        puts "  $cell_name: DIN_WIDTH=$din_width, DOUT_WIDTH=$dout_width, FROM=$din_from, TO=$din_to"
    }
}

puts "✅ 修復步驟 5: 最終驗證..."
if {[catch {validate_bd_design} result]} {
    puts " 設計驗證失敗: $result"
} else {
    puts "✅ 設計驗證通過"
}
save_bd_design
update_compile_order -fileset sources_1
set top_module [get_property top [current_fileset]]
puts "📋 當前頂層模組: $top_module"
puts "🎉 位寬修復完成！"

puts "📂 專案檔案結構檢查:"
set all_sources [get_files]
puts "📄 所有源檔案:"
foreach src $all_sources { puts "  - $src" }
set constraint_files [get_files -of_objects [get_filesets constrs_1]]
puts "📍 約束檔案:"
foreach const $constraint_files { puts "  - $const" }
puts "🚀 現在可以繼續執行綜合步驟了！\n"

# step14-1: 設定頂層模組 (手動調整路徑)
puts "🔧 步驟 A: 設定頂層模組..."
set wrapper_file "C:/Users/ben20/project_6/project_6.srcs/sources_1/bd/button_control_bd/hdl/button_control_bd_wrapper.v"
if {[file exists $wrapper_file]} {
    set_property top button_control_bd_wrapper [current_fileset]
    puts "✅ 頂層模組已設定為: button_control_bd_wrapper"
} else {
    puts " wrapper 檔案不存在"
}
puts ""

# step14-2: 創建 xdc 約束檔案
puts "📍 步驟 B: 創建約束檔案..."
set project_dir [get_property directory [current_project]]
set xdc_file "$project_dir/pynq_constraints.xdc"
set xdc_content {# PYNQ-Z1/Z2 約束檔案

# 按鈕約束
set_property PACKAGE_PIN D19 [get_ports {buttons_4bits_tri_i[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {buttons_4bits_tri_i[0]}]
set_property PULLDOWN true [get_ports {buttons_4bits_tri_i[0]}]

set_property PACKAGE_PIN D20 [get_ports {buttons_4bits_tri_i[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {buttons_4bits_tri_i[1]}]
set_property PULLDOWN true [get_ports {buttons_4bits_tri_i[1]}]

set_property PACKAGE_PIN L20 [get_ports {buttons_4bits_tri_i[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {buttons_4bits_tri_i[2]}]
set_property PULLDOWN true [get_ports {buttons_4bits_tri_i[2]}]

set_property PACKAGE_PIN L19 [get_ports {buttons_4bits_tri_i[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {buttons_4bits_tri_i[3]}]
set_property PULLDOWN true [get_ports {buttons_4bits_tri_i[3]}]

# LED 約束
set_property PACKAGE_PIN R14 [get_ports {leds_4bits_tri_o[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {leds_4bits_tri_o[0]}]
set_property DRIVE 8 [get_ports {leds_4bits_tri_o[0]}]

set_property PACKAGE_PIN P14 [get_ports {leds_4bits_tri_o[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {leds_4bits_tri_o[1]}]
set_property DRIVE 8 [get_ports {leds_4bits_tri_o[1]}]

set_property PACKAGE_PIN N16 [get_ports {leds_4bits_tri_o[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {leds_4bits_tri_o[2]}]
set_property DRIVE 8 [get_ports {leds_4bits_tri_o[2]}]

set_property PACKAGE_PIN M14 [get_ports {leds_4bits_tri_o[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {leds_4bits_tri_o[3]}]
set_property DRIVE 8 [get_ports {leds_4bits_tri_o[3]}]

# 虛假路徑約束
set_false_path -from [get_ports {buttons_4bits_tri_i[*]}]
set_false_path -to [get_ports {leds_4bits_tri_o[*]}]}
set xdc_handle [open $xdc_file w]
puts $xdc_handle $xdc_content
close $xdc_handle
add_files -fileset constrs_1 -norecurse $xdc_file
puts "✅ 約束檔案已創建並添加: $xdc_file"
puts ""

# step15: 更新編譯順序
puts "🔄 步驟 15: 更新編譯順序..."
update_compile_order -fileset sources_1
update_compile_order -fileset constrs_1
puts "✅ 步驟 15 完成 - 編譯順序更新\n"

# step16: 開始綜合
puts "⚡ 步驟 16: 開始綜合..."
puts "⏱️  這可能需要 5-10 分鐘，請耐心等待..."
launch_runs synth_1 -jobs 4
wait_on_run synth_1
set synth_status [get_property STATUS [get_runs synth_1]]
set synth_progress [get_property PROGRESS [get_runs synth_1]]
puts "📊 綜合狀態: $synth_status"
puts "📊 綜合進度: $synth_progress"
if {$synth_status == "synth_design Complete!"} {
    puts "✅ 步驟 16 完成 - 綜合成功"
    open_run synth_1 -name synth_1
    puts "📈 資源使用報告:"
    report_utilization -file utilization_synth.rpt
    puts "  📊 綜合完成，資源報告已生成"
} else {
    puts " 綜合失敗，請檢查錯誤訊息"
    puts "🔍 檢查訊息視窗中的錯誤報告"
}
puts ""

# step17: 開始實作
puts "🏗️  步驟 17: 開始實作..."
puts "⏱️  這可能需要 10-15 分鐘，請耐心等待..."
launch_runs impl_1 -jobs 4
wait_on_run impl_1
set impl_status [get_property STATUS [get_runs impl_1]]
set impl_progress [get_property PROGRESS [get_runs impl_1]]
puts "📊 實作狀態: $impl_status"
puts "📊 實作進度: $impl_progress"
if {$impl_status == "route_design Complete!"} {
    puts "✅ 步驟 17 完成 - 實作成功"
    open_run impl_1 -name impl_1
    puts "⏰ 時序分析報告:"
    report_timing_summary -file timing_summary.rpt
} else {
    puts " 實作失敗，請檢查錯誤訊息"
}
puts ""

# step18: 生成 Bitstream
puts "💾 步驟 18: 生成 Bitstream..."
puts "⏱️  這可能需要 5-10 分鐘..."
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
set bitstream_status [get_property STATUS [get_runs impl_1]]
if {[string match "*write_bitstream Complete*" $bitstream_status]} {
    puts "✅ 步驟 18 完成 - Bitstream 生成成功"
    set bit_file [glob -nocomplain "[get_property directory [current_project]]/*.runs/impl_1/*.bit"]
    set hwh_file [glob -nocomplain "[get_property directory [current_project]]/*.srcs/sources_1/bd/*/hw_handoff/*.hwh"]
    puts "📂 生成的檔案:"
    puts "  🔧 Bitstream: $bit_file"
    puts "  📋 Hardware Handoff: $hwh_file"
} else {
    puts " Bitstream 生成失敗"
}
puts ""

# step19: 導出硬體（含 HDF/BIT/HWH/TCL）
puts "📦 步驟 19: 導出硬體 (Vivado 2018.3)..."
set export_dir "[get_property directory [current_project]]/export"
file mkdir $export_dir
puts "📂 創建導出目錄: $export_dir"
if {[catch {write_hwdef -force -file "$export_dir/button_control_wrapper.hdf"} err]} {
    puts "⚠️  write_hwdef 失敗: $err"
    puts "🔄 嘗試替代方法..."
    set project_dir [get_property directory [current_project]]
    set bit_files [glob -nocomplain "$project_dir/*.runs/impl_1/*.bit"]
    set hwh_files [glob -nocomplain "$project_dir/*.srcs/sources_1/bd/*/hw_handoff/*.hwh"]
    if {$bit_files != ""} {
        set bit_file [lindex $bit_files 0]
        file copy -force $bit_file "$export_dir/"
        puts "✅ 複製 Bitstream: [file tail $bit_file]"
    } else { puts "❌ 找不到 Bitstream 檔案" }
    if {$hwh_files != ""} {
        set hwh_file [lindex $hwh_files 0]
        file copy -force $hwh_file "$export_dir/"
        puts "✅ 複製 Hardware Handoff: [file tail $hwh_file]"
    } else { puts "❌ 找不到 HWH 檔案" }
    set tcl_file "$export_dir/button_control_bd.tcl"
    write_bd_tcl -force $tcl_file
    puts "✅ 導出 BD TCL: [file tail $tcl_file]"
} else {
    puts "✅ HDF 檔案已生成: $export_dir/button_control_wrapper.hdf"
}
puts ""

# step20: 收集所有重要檔案
puts "📋 步驟 19b: 收集所有重要檔案..."
set project_dir [get_property directory [current_project]]
puts "🔍 搜尋重要檔案..."
set bit_files [glob -nocomplain "$project_dir/*.runs/impl_1/*.bit"]
set hwh_files [glob -nocomplain "$project_dir/*.srcs/sources_1/bd/*/hw_handoff/*.hwh"]
set mmi_files [glob -nocomplain "$project_dir/*.runs/impl_1/*.mmi"]
set ltx_files [glob -nocomplain "$project_dir/*.runs/impl_1/*.ltx"]
puts "📊 找到的檔案:"
if {$bit_files != ""} {
    foreach bit $bit_files {
        puts "  🔧 Bitstream: $bit"
        file copy -force $bit "$export_dir/[file tail $bit]"
    }
} else { puts "  ❌ 未找到 .bit 檔案" }
if {$hwh_files != ""} {
    foreach hwh $hwh_files {
        puts "  📋 Hardware Handoff: $hwh"
        file copy -force $hwh "$export_dir/[file tail $hwh]"
    }
} else { puts "  ❌ 未找到 .hwh 檔案" }
if {$mmi_files != ""} {
    foreach mmi $mmi_files {
        puts "  📝 MMI: $mmi"
        file copy -force $mmi "$export_dir/[file tail $mmi]"
    }
}
if {$ltx_files != ""} {
    foreach ltx $ltx_files {
        puts "  🔍 LTX: $ltx"
        file copy -force $ltx "$export_dir/[file tail $ltx]"
    }
}
puts ""

# step20: 創建使用說明
puts "📖 步驟 19c: 創建使用說明..."
set readme_content "# PYNQ 按鈕控制系統\n\n## 生成時間\n[clock format [clock seconds]]\n\n## 檔案說明\n- *.bit: FPGA 配置檔案 (Bitstream)\n- *.hwh: 硬體描述檔案 (Hardware Handoff)\n- *.hdf: 硬體定義檔案 (適用於舊版 PYNQ)\n- *.tcl: Block Design TCL 腳本\n\n## 使用方法\n1. 將 .bit 和 .hwh 檔案複製到 PYNQ\n2. 在 Python 中載入 Overlay:\n   ```python\n   from pynq import Overlay\n   overlay = Overlay('檔案名.bit')\n   ```\n\n## 按鈕功能\n- BTN0 (D19): 對比度減少 🔻\n- BTN1 (D20): 對比度增加 🔺\n- BTN2 (L20): 亮度減少 🔻\n- BTN3 (L19): 亮度增加 🔺\n\n## 地址映射\n根據設計，AXI GPIO 的地址映射如下：\n- 按鈕 GPIO: 0x41200000\n- LED GPIO: 0x41210000\n\n## 注意事項\n- 確保 PYNQ 映像檔版本相容\n- 檔案名稱要一致 (.bit 和 .hwh)\n- 在 PYNQ 上需要有相應的 Python 驅動程式"
set readme_file [open "$export_dir/README.md" w]
puts $readme_file $readme_content
close $readme_file
puts "✅ 使用說明已創建: README.md"
puts ""

# step21: 導出檔案清單
set export_files [glob -nocomplain "$export_dir/*"]
puts "📋 導出目錄內容 ($export_dir):"
foreach file $export_files {
    puts "  📄 [file tail $file]"
}

