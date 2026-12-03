-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboPARTY_EXT_ID_HIST

create procedure [sp_MSupd_dboPARTY_EXT_ID_HIST]
  @c1 varchar(12) = NULL,
  @c2 numeric(4,0) = NULL,
  @c3 varchar(2) = NULL,
  @c4 varchar(255) = NULL,
  @c5 varchar(16) = NULL,
  @pkc1 varchar(12) = NULL,
  @pkc2 numeric(4,0) = NULL,
  @pkc3 varchar(2) = NULL,
  @bitmap binary(1)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4)  begin 
update [FGEN_SG].[PARTY_EXT_ID_HIST] set
  [PARTYID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [PARTYID] end,
  [SCN] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [SCN] end,
  [PURPOSE] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [PURPOSE] end,
  [ID] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [ID] end,
  [COUNTRY] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [COUNTRY] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
  and [PURPOSE] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[PURPOSE] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_EXT_ID_HIST]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[PARTY_EXT_ID_HIST] set
  [ID] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [ID] end,
  [COUNTRY] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [COUNTRY] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
  and [PURPOSE] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[PURPOSE] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_EXT_ID_HIST]', @param2=@primarykey_text   End
end 
end 
