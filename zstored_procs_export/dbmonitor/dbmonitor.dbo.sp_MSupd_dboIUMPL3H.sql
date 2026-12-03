-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIUMPL3H

create procedure [sp_MSupd_dboIUMPL3H]
  @c1 varchar(16) = NULL,
  @c2 varchar(5) = NULL,
  @c3 varchar(2) = NULL,
  @c4 varchar(6) = NULL,
  @c5 varchar(3) = NULL,
  @c6 varchar(3) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc2 varchar(5) = NULL,
  @pkc3 varchar(2) = NULL,
  @pkc4 varchar(6) = NULL,
  @bitmap binary(1)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4) or   (substring(@bitmap,1,1) & 8 = 8)  begin 
update [FGEN_SG].[IUMPL3H] set
  [IUWP3_POL_NO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IUWP3_POL_NO] end,
  [IUWP3_ITEM_NO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IUWP3_ITEM_NO] end,
  [IUWP3_SECT_NO] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IUWP3_SECT_NO] end,
  [IUWP3_COVG_CD] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP3_COVG_CD] end,
  [IUWP3_INCP_ENDT_NO] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP3_INCP_ENDT_NO] end,
  [IUWP3_LAST_POL_ENDT_NO] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP3_LAST_POL_ENDT_NO] end   where [IUWP3_POL_NO] = @pkc1
  and [IUWP3_ITEM_NO] = @pkc2
  and [IUWP3_SECT_NO] = @pkc3
  and [IUWP3_COVG_CD] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP3_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_ITEM_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_SECT_NO] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_COVG_CD] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL3H]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IUMPL3H] set
  [IUWP3_INCP_ENDT_NO] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP3_INCP_ENDT_NO] end,
  [IUWP3_LAST_POL_ENDT_NO] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP3_LAST_POL_ENDT_NO] end   where [IUWP3_POL_NO] = @pkc1
  and [IUWP3_ITEM_NO] = @pkc2
  and [IUWP3_SECT_NO] = @pkc3
  and [IUWP3_COVG_CD] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP3_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_ITEM_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_SECT_NO] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_COVG_CD] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL3H]', @param2=@primarykey_text   End
end 
end 
