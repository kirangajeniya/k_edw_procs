-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboFIC_CURRENCY_EXCHRT

create procedure [sp_MSupd_dboFIC_CURRENCY_EXCHRT]
  @c1 varchar(4) = NULL,
  @c2 numeric(6,0) = NULL,
  @c3 numeric(6,0) = NULL,
  @c4 numeric(12,6) = NULL,
  @c5 numeric(12,6) = NULL,
  @c6 varchar(30) = NULL,
  @c7 numeric(6,0) = NULL,
  @c8 numeric(6,0) = NULL,
  @c9 char(36) = NULL,
  @c10 uniqueidentifier = NULL,
  @pkc1 varchar(4) = NULL,
  @pkc2 numeric(6,0) = NULL,
  @pkc3 numeric(6,0) = NULL,
  @bitmap binary(2)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4)  begin 
update [FGEN_SG].[FIC_CURRENCY_EXCHRT] set
  [CREX_CURR_CD] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [CREX_CURR_CD] end,
  [CREX_FROM_DT] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [CREX_FROM_DT] end,
  [CREX_TO_DT] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [CREX_TO_DT] end,
  [CREX_BUY_RATE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [CREX_BUY_RATE] end,
  [CREX_SELL_RATE] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [CREX_SELL_RATE] end,
  [CREX_ENT_ID] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [CREX_ENT_ID] end,
  [CREX_ENT_DT] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [CREX_ENT_DT] end,
  [CREX_ENT_TM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [CREX_ENT_TM] end,
  [ROWID_] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [ROWID_] end,
  [ROWID] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [ROWID] end   where [CREX_CURR_CD] = @pkc1
  and [CREX_FROM_DT] = @pkc2
  and [CREX_TO_DT] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CREX_CURR_CD] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[CREX_FROM_DT] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[CREX_TO_DT] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FIC_CURRENCY_EXCHRT]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[FIC_CURRENCY_EXCHRT] set
  [CREX_BUY_RATE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [CREX_BUY_RATE] end,
  [CREX_SELL_RATE] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [CREX_SELL_RATE] end,
  [CREX_ENT_ID] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [CREX_ENT_ID] end,
  [CREX_ENT_DT] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [CREX_ENT_DT] end,
  [CREX_ENT_TM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [CREX_ENT_TM] end,
  [ROWID_] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [ROWID_] end,
  [ROWID] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [ROWID] end   where [CREX_CURR_CD] = @pkc1
  and [CREX_FROM_DT] = @pkc2
  and [CREX_TO_DT] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CREX_CURR_CD] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[CREX_FROM_DT] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[CREX_TO_DT] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FIC_CURRENCY_EXCHRT]', @param2=@primarykey_text   End
end 
end 
