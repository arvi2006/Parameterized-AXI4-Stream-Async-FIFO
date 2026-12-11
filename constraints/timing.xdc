
# 1. Define Asynchronous Clocks (100 MHz Write Clock, 66.67 MHz Read Clock)
create_clock -period 10.000 -name s_axis_aclk [get_ports s_axis_aclk]
create_clock -period 15.000 -name m_axis_aclk [get_ports m_axis_aclk]

# 2. Declare the two clock domains physically asynchronous
set_clock_groups -asynchronous \
    -group [get_clocks s_axis_aclk] \
    -group [get_clocks m_axis_aclk]

# 3. Constrain Gray-Code CDC Synchronizer Paths
# Ensures skew between Gray pointer bits is less than 1 destination clock period
set_max_delay -datapath_only -from [get_cells -hier -filter {NAME =~ *wptr_reg*}] \
    -to [get_cells -hier -filter {NAME =~ *rq1_wptr_reg*}] 10.000

set_max_delay -datapath_only -from [get_cells -hier -filter {NAME =~ *rptr_reg*}] \
    -to [get_cells -hier -filter {NAME =~ *wq1_rptr_reg*}] 10.000
