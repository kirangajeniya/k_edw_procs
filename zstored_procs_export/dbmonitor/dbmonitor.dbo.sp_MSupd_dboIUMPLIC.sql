-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIUMPLIC

create procedure [sp_MSupd_dboIUMPLIC]
  @c1 varchar(1) = NULL,
  @c2 numeric(10,0) = NULL,
  @c3 varchar(8) = NULL,
  @c4 varchar(2) = NULL,
  @c5 varchar(6) = NULL,
  @c6 numeric(21,6) = NULL,
  @c7 varchar(1) = NULL,
  @c8 numeric(21,6) = NULL,
  @c9 varchar(16) = NULL,
  @c10 varchar(3) = NULL,
  @c11 varchar(5) = NULL,
  @c12 varchar(2) = NULL,
  @c13 varchar(4) = NULL,
  @c14 numeric(12,6) = NULL,
  @pkc1 varchar(8) = NULL,
  @pkc2 varchar(2) = NULL,
  @pkc3 varchar(6) = NULL,
  @pkc4 varchar(16) = NULL,
  @pkc5 varchar(3) = NULL,
  @pkc6 varchar(5) = NULL,
  @pkc7 varchar(2) = NULL,
  @bitmap binary(2)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 4 = 4) or   (substring(@bitmap,1,1) & 8 = 8) or   (substring(@bitmap,1,1) & 16 = 16) or   (substring(@bitmap,2,1) & 1 = 1) or   (substring(@bitmap,2,1) & 2 = 2) or   (substring(@bitmap,2,1) & 4 = 4) or   (substring(@bitmap,2,1) & 8 = 8)  begin 
update [FGEN_SG].[IUMPLIC] set
  [IACOD_SERV_ID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IACOD_SERV_ID] end,
  [INCOD_ITEM_SYN_KEY] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [INCOD_ITEM_SYN_KEY] end,
  [IACOD_ACC_CD] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IACOD_ACC_CD] end,
  [IACOD_INST_NO] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IACOD_INST_NO] end,
  [IACOD_COVG_CD] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IACOD_COVG_CD] end,
  [ILTOT_COVG_BASE_AMT] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [ILTOT_COVG_BASE_AMT] end,
  [IAFLG_LEVEL] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAFLG_LEVEL] end,
  [ILTOT_COVG_HM_AMT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [ILTOT_COVG_HM_AMT] end,
  [IUWP2_POL_NO] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWP2_POL_NO] end,
  [IUWP2_POL_ENDT_NO] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWP2_POL_ENDT_NO] end,
  [IUWP2_ITEM_NO] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWP2_ITEM_NO] end,
  [IUWP2_SECT_NO] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWP2_SECT_NO] end,
  [IUWP2_PREM_CURR] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWP2_PREM_CURR] end,
  [IUWP2_PREM_CURR_RATE] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWP2_PREM_CURR_RATE] end   where [IACOD_ACC_CD] = @pkc1
  and [IACOD_INST_NO] = @pkc2
  and [IACOD_COVG_CD] = @pkc3
  and [IUWP2_POL_NO] = @pkc4
  and [IUWP2_POL_ENDT_NO] = @pkc5
  and [IUWP2_ITEM_NO] = @pkc6
  and [IUWP2_SECT_NO] = @pkc7
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IACOD_ACC_CD] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IACOD_INST_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IACOD_COVG_CD] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_POL_NO] = ' + convert(nvarchar(100),@pkc4,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc5,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_ITEM_NO] = ' + convert(nvarchar(100),@pkc6,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_SECT_NO] = ' + convert(nvarchar(100),@pkc7,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPLIC]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IUMPLIC] set
  [IACOD_SERV_ID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IACOD_SERV_ID] end,
  [INCOD_ITEM_SYN_KEY] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [INCOD_ITEM_SYN_KEY] end,
  [ILTOT_COVG_BASE_AMT] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [ILTOT_COVG_BASE_AMT] end,
  [IAFLG_LEVEL] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAFLG_LEVEL] end,
  [ILTOT_COVG_HM_AMT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [ILTOT_COVG_HM_AMT] end,
  [IUWP2_PREM_CURR] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWP2_PREM_CURR] end,
  [IUWP2_PREM_CURR_RATE] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWP2_PREM_CURR_RATE] end   where [IACOD_ACC_CD] = @pkc1
  and [IACOD_INST_NO] = @pkc2
  and [IACOD_COVG_CD] = @pkc3
  and [IUWP2_POL_NO] = @pkc4
  and [IUWP2_POL_ENDT_NO] = @pkc5
  and [IUWP2_ITEM_NO] = @pkc6
  and [IUWP2_SECT_NO] = @pkc7
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IACOD_ACC_CD] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IACOD_INST_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IACOD_COVG_CD] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_POL_NO] = ' + convert(nvarchar(100),@pkc4,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc5,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_ITEM_NO] = ' + convert(nvarchar(100),@pkc6,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_SECT_NO] = ' + convert(nvarchar(100),@pkc7,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPLIC]', @param2=@primarykey_text   End
end 
end 
