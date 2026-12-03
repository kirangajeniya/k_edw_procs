-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIUMPL2T

create procedure [sp_MSupd_dboIUMPL2T]
  @c1 varchar(16) = NULL,
  @c2 varchar(5) = NULL,
  @c3 varchar(2) = NULL,
  @c4 varchar(3) = NULL,
  @c5 varchar(100) = NULL,
  @c6 varchar(15) = NULL,
  @c7 text = NULL,
  @c8 text = NULL,
  @c9 numeric(4,0) = NULL,
  @c10 char(1) = NULL,
  @c11 char(1) = NULL,
  @c12 varchar(2) = NULL,
  @c13 numeric(4,0) = NULL,
  @c14 numeric(4,0) = NULL,
  @c15 numeric(4,0) = NULL,
  @c16 char(1) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc3 varchar(5) = NULL,
  @pkc4 varchar(2) = NULL,
  @pkc2 varchar(3) = NULL,
  @bitmap binary(2)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 8 = 8) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4)  begin 
update [FGEN_SG].[IUMPL2T] set
  [IUWP2_POL_NO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IUWP2_POL_NO] end,
  [IUWP2_ITEM_NO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IUWP2_ITEM_NO] end,
  [IUWP2_SECT_NO] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IUWP2_SECT_NO] end,
  [IUWP2_POL_ENDT_NO] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP2_POL_ENDT_NO] end,
  [IUWP2_TR_TRVL_CTRY_CD] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP2_TR_TRVL_CTRY_CD] end,
  [IUWP2_TR_TRVL_TYPE_CD] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP2_TR_TRVL_TYPE_CD] end,
  [IUWP2_TR_INS_DEFN_DTL] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWP2_TR_INS_DEFN_DTL] end,
  [IUWP2_TR_INS_ELG] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IUWP2_TR_INS_ELG] end,
  [IUWP2_TR_UNNAMED_PAX_CNT] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWP2_TR_UNNAMED_PAX_CNT] end,
  [IUWP2_TR_DTL_AVAIL_FLG] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWP2_TR_DTL_AVAIL_FLG] end,
  [IUWP2_TR_PRIVLG_APPLY_FLG] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWP2_TR_PRIVLG_APPLY_FLG] end,
  [IUWP2_TR_PREM_TYPE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWP2_TR_PREM_TYPE] end,
  [IUWP2_TR_PAX_CNT] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWP2_TR_PAX_CNT] end,
  [IUWP2_TR_TRV_TOTAL_TRIP] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWP2_TR_TRV_TOTAL_TRIP] end,
  [IUWP2_TR_AVG_DURN_PER_TRIP] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IUWP2_TR_AVG_DURN_PER_TRIP] end,
  [IUWP2_TR_INS_TRVL_FLG] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IUWP2_TR_INS_TRVL_FLG] end   where [IUWP2_POL_NO] = @pkc1
  and [IUWP2_POL_ENDT_NO] = @pkc2
  and [IUWP2_ITEM_NO] = @pkc3
  and [IUWP2_SECT_NO] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP2_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_ITEM_NO] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_SECT_NO] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL2T]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IUMPL2T] set
  [IUWP2_TR_TRVL_CTRY_CD] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP2_TR_TRVL_CTRY_CD] end,
  [IUWP2_TR_TRVL_TYPE_CD] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP2_TR_TRVL_TYPE_CD] end,
  [IUWP2_TR_INS_DEFN_DTL] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWP2_TR_INS_DEFN_DTL] end,
  [IUWP2_TR_INS_ELG] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IUWP2_TR_INS_ELG] end,
  [IUWP2_TR_UNNAMED_PAX_CNT] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWP2_TR_UNNAMED_PAX_CNT] end,
  [IUWP2_TR_DTL_AVAIL_FLG] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWP2_TR_DTL_AVAIL_FLG] end,
  [IUWP2_TR_PRIVLG_APPLY_FLG] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWP2_TR_PRIVLG_APPLY_FLG] end,
  [IUWP2_TR_PREM_TYPE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWP2_TR_PREM_TYPE] end,
  [IUWP2_TR_PAX_CNT] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWP2_TR_PAX_CNT] end,
  [IUWP2_TR_TRV_TOTAL_TRIP] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWP2_TR_TRV_TOTAL_TRIP] end,
  [IUWP2_TR_AVG_DURN_PER_TRIP] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IUWP2_TR_AVG_DURN_PER_TRIP] end,
  [IUWP2_TR_INS_TRVL_FLG] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IUWP2_TR_INS_TRVL_FLG] end   where [IUWP2_POL_NO] = @pkc1
  and [IUWP2_POL_ENDT_NO] = @pkc2
  and [IUWP2_ITEM_NO] = @pkc3
  and [IUWP2_SECT_NO] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP2_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_ITEM_NO] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_SECT_NO] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL2T]', @param2=@primarykey_text   End
end 
end 
