-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboPARTY_NAME_HIST

create procedure [sp_MSupd_dboPARTY_NAME_HIST]
  @c1 varchar(12) = NULL,
  @c2 numeric(4,0) = NULL,
  @c3 varchar(25) = NULL,
  @c4 varchar(25) = NULL,
  @c5 char(1) = NULL,
  @c6 varchar(30) = NULL,
  @c7 varchar(30) = NULL,
  @c8 varchar(30) = NULL,
  @c9 varchar(30) = NULL,
  @c10 varchar(30) = NULL,
  @c11 varchar(90) = NULL,
  @c12 varchar(120) = NULL,
  @c13 char(1) = NULL,
  @pkc1 varchar(12) = NULL,
  @pkc2 numeric(4,0) = NULL,
  @bitmap binary(2)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2)  begin 
update [FGEN_SG].[PARTY_NAME_HIST] set
  [PARTYID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [PARTYID] end,
  [SCN] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [SCN] end,
  [PREFIX] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [PREFIX] end,
  [SUFFIX] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [SUFFIX] end,
  [SURNAME_FIRST] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [SURNAME_FIRST] end,
  [ALIAS] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [ALIAS] end,
  [FIRST_NAME] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [FIRST_NAME] end,
  [LAST_NAME] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [LAST_NAME] end,
  [MIDDLE_NAME] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [MIDDLE_NAME] end,
  [NICK_NAME] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [NICK_NAME] end,
  [FULL_NAME] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [FULL_NAME] end,
  [NAME2] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [NAME2] end,
  [PRINT_PREFIX_SUFFIX] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [PRINT_PREFIX_SUFFIX] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_NAME_HIST]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[PARTY_NAME_HIST] set
  [PREFIX] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [PREFIX] end,
  [SUFFIX] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [SUFFIX] end,
  [SURNAME_FIRST] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [SURNAME_FIRST] end,
  [ALIAS] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [ALIAS] end,
  [FIRST_NAME] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [FIRST_NAME] end,
  [LAST_NAME] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [LAST_NAME] end,
  [MIDDLE_NAME] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [MIDDLE_NAME] end,
  [NICK_NAME] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [NICK_NAME] end,
  [FULL_NAME] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [FULL_NAME] end,
  [NAME2] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [NAME2] end,
  [PRINT_PREFIX_SUFFIX] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [PRINT_PREFIX_SUFFIX] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_NAME_HIST]', @param2=@primarykey_text   End
end 
end 
