-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIUMPL2H

create procedure [sp_MSupd_dboIUMPL2H]
  @c1 varchar(16) = NULL,
  @c2 varchar(5) = NULL,
  @c3 varchar(2) = NULL,
  @c4 varchar(3) = NULL,
  @c5 varchar(2) = NULL,
  @c6 numeric(2,0) = NULL,
  @c7 varchar(3) = NULL,
  @c8 varchar(30) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc2 varchar(5) = NULL,
  @pkc3 varchar(2) = NULL,
  @bitmap binary(1)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4)  begin 
update [FGEN_SG].[IUMPL2H] set
  [IUWP2_POL_NO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IUWP2_POL_NO] end,
  [IUWP2_ITEM_NO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IUWP2_ITEM_NO] end,
  [IUWP2_SECT_NO] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IUWP2_SECT_NO] end,
  [IUWP2_INCP_ENDT_NO] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP2_INCP_ENDT_NO] end,
  [IUWP2_ITEM_STATUS] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP2_ITEM_STATUS] end,
  [IUWP2_LAST_COVG_SEQ] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP2_LAST_COVG_SEQ] end,
  [IUWP2_LAST_POL_ENDT_NO] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWP2_LAST_POL_ENDT_NO] end,
  [PLANINSMAP_ID] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [PLANINSMAP_ID] end   where [IUWP2_POL_NO] = @pkc1
  and [IUWP2_ITEM_NO] = @pkc2
  and [IUWP2_SECT_NO] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP2_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_ITEM_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_SECT_NO] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL2H]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IUMPL2H] set
  [IUWP2_INCP_ENDT_NO] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP2_INCP_ENDT_NO] end,
  [IUWP2_ITEM_STATUS] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP2_ITEM_STATUS] end,
  [IUWP2_LAST_COVG_SEQ] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP2_LAST_COVG_SEQ] end,
  [IUWP2_LAST_POL_ENDT_NO] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWP2_LAST_POL_ENDT_NO] end,
  [PLANINSMAP_ID] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [PLANINSMAP_ID] end   where [IUWP2_POL_NO] = @pkc1
  and [IUWP2_ITEM_NO] = @pkc2
  and [IUWP2_SECT_NO] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP2_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_ITEM_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_SECT_NO] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL2H]', @param2=@primarykey_text   End
end 
end 
