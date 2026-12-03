-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIUMPLIT

create procedure [sp_MSupd_dboIUMPLIT]
  @c1 varchar(16) = NULL,
  @c2 varchar(3) = NULL,
  @c3 varchar(12) = NULL,
  @c4 varchar(2) = NULL,
  @c5 numeric(6,0) = NULL,
  @c6 numeric(21,6) = NULL,
  @c7 numeric(21,6) = NULL,
  @c8 numeric(21,6) = NULL,
  @c9 numeric(21,6) = NULL,
  @c10 numeric(21,6) = NULL,
  @c11 numeric(21,6) = NULL,
  @c12 numeric(21,6) = NULL,
  @c13 numeric(21,6) = NULL,
  @c14 numeric(21,6) = NULL,
  @c15 numeric(21,6) = NULL,
  @c16 numeric(21,6) = NULL,
  @c17 numeric(21,6) = NULL,
  @c18 varchar(8) = NULL,
  @c19 varchar(1) = NULL,
  @c20 varchar(1) = NULL,
  @c21 varchar(4) = NULL,
  @c22 varchar(1) = NULL,
  @c23 varchar(4) = NULL,
  @c24 numeric(12,6) = NULL,
  @c25 varchar(4) = NULL,
  @c26 numeric(12,6) = NULL,
  @c27 numeric(21,6) = NULL,
  @c28 numeric(21,6) = NULL,
  @c29 numeric(21,6) = NULL,
  @c30 numeric(21,6) = NULL,
  @c31 numeric(21,6) = NULL,
  @c32 numeric(21,6) = NULL,
  @c33 numeric(21,6) = NULL,
  @c34 numeric(21,6) = NULL,
  @c35 numeric(21,6) = NULL,
  @c36 numeric(21,6) = NULL,
  @c37 numeric(21,6) = NULL,
  @c38 numeric(21,6) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc2 varchar(3) = NULL,
  @pkc3 varchar(12) = NULL,
  @pkc4 varchar(2) = NULL,
  @pkc5 varchar(4) = NULL,
  @bitmap binary(5)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4) or   (substring(@bitmap,1,1) & 8 = 8) or   (substring(@bitmap,3,1) & 64 = 64)  begin 
update [FGEN_SG].[IUMPLIT] set
  [IUWPI_POL_NO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IUWPI_POL_NO] end,
  [IUWPI_POL_ENDT_NO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IUWPI_POL_ENDT_NO] end,
  [IUWPI_ACC_CD] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IUWPI_ACC_CD] end,
  [IUWPI_INST_NO] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWPI_INST_NO] end,
  [IUWPI_INST_DT] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWPI_INST_DT] end,
  [IUWPI_GPREM] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWPI_GPREM] end,
  [IUWPI_DISC] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWPI_DISC] end,
  [IUWPI_CHRGS] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IUWPI_CHRGS] end,
  [IUWPI_STDT] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWPI_STDT] end,
  [IUWPI_TAX] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWPI_TAX] end,
  [IUWPI_COMM] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWPI_COMM] end,
  [IUWPI_COMMTAX] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWPI_COMMTAX] end,
  [IUWPI_ORCOMM] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWPI_ORCOMM] end,
  [IUWPI_ORCOMMTAX] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWPI_ORCOMMTAX] end,
  [IUWPI_NETPREM] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IUWPI_NETPREM] end,
  [IUWPI_CLI_VOS] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IUWPI_CLI_VOS] end,
  [IUWPI_AGT_VOS] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IUWPI_AGT_VOS] end,
  [IUWPI_SOURCE_TYPE] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IUWPI_SOURCE_TYPE] end,
  [IUWP1_POST_ACC_FLG] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IUWP1_POST_ACC_FLG] end,
  [IUWP1_REVERSE_FLG] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IUWP1_REVERSE_FLG] end,
  [IUWP1_PAY_MTHD] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IUWP1_PAY_MTHD] end,
  [IUWP1_RECEIVED_FLG] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IUWP1_RECEIVED_FLG] end,
  [IUWPI_PREM_CURR] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IUWPI_PREM_CURR] end,
  [IUWPI_PREM_CURR_RATE] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IUWPI_PREM_CURR_RATE] end,
  [IUWPI_SI_CURR] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IUWPI_SI_CURR] end,
  [IUWPI_SI_CURR_RATE] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IUWPI_SI_CURR_RATE] end,
  [IUWPI_GPREM_BASE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IUWPI_GPREM_BASE] end,
  [IUWPI_NETPREM_BASE] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IUWPI_NETPREM_BASE] end,
  [IUWPI_DISC_BASE] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IUWPI_DISC_BASE] end,
  [IUWPI_CHRGS_BASE] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IUWPI_CHRGS_BASE] end,
  [IUWPI_STDT_BASE] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IUWPI_STDT_BASE] end,
  [IUWPI_TAX_BASE] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IUWPI_TAX_BASE] end,
  [IUWPI_COMM_BASE] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IUWPI_COMM_BASE] end,
  [IUWPI_COMMTAX_BASE] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IUWPI_COMMTAX_BASE] end,
  [IUWPI_ORCOMM_BASE] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IUWPI_ORCOMM_BASE] end,
  [IUWPI_ORCOMMTAX_BASE] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IUWPI_ORCOMMTAX_BASE] end,
  [IUWPI_CLI_VOS_BASE] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IUWPI_CLI_VOS_BASE] end,
  [IUWPI_AGT_VOS_BASE] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IUWPI_AGT_VOS_BASE] end   where [IUWPI_POL_NO] = @pkc1
  and [IUWPI_POL_ENDT_NO] = @pkc2
  and [IUWPI_ACC_CD] = @pkc3
  and [IUWPI_INST_NO] = @pkc4
  and [IUWPI_PREM_CURR] = @pkc5
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWPI_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWPI_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWPI_ACC_CD] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWPI_INST_NO] = ' + convert(nvarchar(100),@pkc4,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWPI_PREM_CURR] = ' + convert(nvarchar(100),@pkc5,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPLIT]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IUMPLIT] set
  [IUWPI_INST_DT] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWPI_INST_DT] end,
  [IUWPI_GPREM] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWPI_GPREM] end,
  [IUWPI_DISC] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWPI_DISC] end,
  [IUWPI_CHRGS] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IUWPI_CHRGS] end,
  [IUWPI_STDT] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWPI_STDT] end,
  [IUWPI_TAX] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWPI_TAX] end,
  [IUWPI_COMM] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWPI_COMM] end,
  [IUWPI_COMMTAX] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWPI_COMMTAX] end,
  [IUWPI_ORCOMM] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWPI_ORCOMM] end,
  [IUWPI_ORCOMMTAX] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWPI_ORCOMMTAX] end,
  [IUWPI_NETPREM] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IUWPI_NETPREM] end,
  [IUWPI_CLI_VOS] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IUWPI_CLI_VOS] end,
  [IUWPI_AGT_VOS] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IUWPI_AGT_VOS] end,
  [IUWPI_SOURCE_TYPE] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IUWPI_SOURCE_TYPE] end,
  [IUWP1_POST_ACC_FLG] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IUWP1_POST_ACC_FLG] end,
  [IUWP1_REVERSE_FLG] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IUWP1_REVERSE_FLG] end,
  [IUWP1_PAY_MTHD] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IUWP1_PAY_MTHD] end,
  [IUWP1_RECEIVED_FLG] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IUWP1_RECEIVED_FLG] end,
  [IUWPI_PREM_CURR_RATE] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IUWPI_PREM_CURR_RATE] end,
  [IUWPI_SI_CURR] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IUWPI_SI_CURR] end,
  [IUWPI_SI_CURR_RATE] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IUWPI_SI_CURR_RATE] end,
  [IUWPI_GPREM_BASE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IUWPI_GPREM_BASE] end,
  [IUWPI_NETPREM_BASE] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IUWPI_NETPREM_BASE] end,
  [IUWPI_DISC_BASE] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IUWPI_DISC_BASE] end,
  [IUWPI_CHRGS_BASE] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IUWPI_CHRGS_BASE] end,
  [IUWPI_STDT_BASE] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IUWPI_STDT_BASE] end,
  [IUWPI_TAX_BASE] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IUWPI_TAX_BASE] end,
  [IUWPI_COMM_BASE] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IUWPI_COMM_BASE] end,
  [IUWPI_COMMTAX_BASE] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IUWPI_COMMTAX_BASE] end,
  [IUWPI_ORCOMM_BASE] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IUWPI_ORCOMM_BASE] end,
  [IUWPI_ORCOMMTAX_BASE] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IUWPI_ORCOMMTAX_BASE] end,
  [IUWPI_CLI_VOS_BASE] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IUWPI_CLI_VOS_BASE] end,
  [IUWPI_AGT_VOS_BASE] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IUWPI_AGT_VOS_BASE] end   where [IUWPI_POL_NO] = @pkc1
  and [IUWPI_POL_ENDT_NO] = @pkc2
  and [IUWPI_ACC_CD] = @pkc3
  and [IUWPI_INST_NO] = @pkc4
  and [IUWPI_PREM_CURR] = @pkc5
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWPI_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWPI_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWPI_ACC_CD] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWPI_INST_NO] = ' + convert(nvarchar(100),@pkc4,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWPI_PREM_CURR] = ' + convert(nvarchar(100),@pkc5,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPLIT]', @param2=@primarykey_text   End
end 
end 
