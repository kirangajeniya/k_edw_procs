-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboPARTY_PHONE_HIST

create procedure [sp_MSupd_dboPARTY_PHONE_HIST]
  @c1 varchar(12) = NULL,
  @c2 numeric(4,0) = NULL,
  @c3 varchar(2) = NULL,
  @c4 varchar(16) = NULL,
  @c5 varchar(16) = NULL,
  @c6 varchar(20) = NULL,
  @c7 varchar(16) = NULL,
  @c8 varchar(255) = NULL,
  @c9 varchar(30) = NULL,
  @c10 varchar(30) = NULL,
  @c11 varchar(255) = NULL,
  @c12 varchar(30) = NULL,
  @pkc1 varchar(12) = NULL,
  @pkc2 numeric(4,0) = NULL,
  @pkc3 varchar(2) = NULL,
  @bitmap binary(2)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4)  begin 
update [FGEN_SG].[PARTY_PHONE_HIST] set
  [PARTYID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [PARTYID] end,
  [SCN] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [SCN] end,
  [PURPOSE] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [PURPOSE] end,
  [COUNTRY_CODE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [COUNTRY_CODE] end,
  [AREA_CODE] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [AREA_CODE] end,
  [PHONE_CODE] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [PHONE_CODE] end,
  [EXTN_CODE] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [EXTN_CODE] end,
  [SP_EMAIL] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [SP_EMAIL] end,
  [SP_NAME] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [SP_NAME] end,
  [SP_PHONE] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [SP_PHONE] end,
  [SP_WEB_ID] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [SP_WEB_ID] end,
  [OLD_PHONE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [OLD_PHONE] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
  and [PURPOSE] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[PURPOSE] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_PHONE_HIST]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[PARTY_PHONE_HIST] set
  [COUNTRY_CODE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [COUNTRY_CODE] end,
  [AREA_CODE] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [AREA_CODE] end,
  [PHONE_CODE] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [PHONE_CODE] end,
  [EXTN_CODE] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [EXTN_CODE] end,
  [SP_EMAIL] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [SP_EMAIL] end,
  [SP_NAME] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [SP_NAME] end,
  [SP_PHONE] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [SP_PHONE] end,
  [SP_WEB_ID] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [SP_WEB_ID] end,
  [OLD_PHONE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [OLD_PHONE] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
  and [PURPOSE] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[PURPOSE] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_PHONE_HIST]', @param2=@primarykey_text   End
end 
end 
