-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboPARTY_CORP_HIST

create procedure [sp_MSupd_dboPARTY_CORP_HIST]
  @c1 varchar(12) = NULL,
  @c2 numeric(4,0) = NULL,
  @c3 varchar(12) = NULL,
  @c4 varchar(10) = NULL,
  @c5 varbinary(max) = NULL,
  @c6 numeric(21,6) = NULL,
  @c7 float = NULL,
  @c8 varchar(16) = NULL,
  @c9 varchar(16) = NULL,
  @c10 varchar(12) = NULL,
  @c11 varchar(255) = NULL,
  @c12 varchar(12) = NULL,
  @c13 varchar(100) = NULL,
  @c14 numeric(4,0) = NULL,
  @c15 varchar(10) = NULL,
  @c16 varchar(10) = NULL,
  @c17 datetime2(0) = NULL,
  @pkc1 varchar(12) = NULL,
  @pkc2 numeric(4,0) = NULL,
  @bitmap binary(3)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2)  begin 
update [FGEN_SG].[PARTY_CORP_HIST] set
  [PARTYID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [PARTYID] end,
  [SCN] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [SCN] end,
  [BRANCH] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [BRANCH] end,
  [CURRENCY] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [CURRENCY] end,
  [LOGO] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [LOGO] end,
  [NET_WORTH] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [NET_WORTH] end,
  [NUMBER_OF_EMPLOYES] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [NUMBER_OF_EMPLOYES] end,
  [ORG_CODE] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [ORG_CODE] end,
  [ORG_CODE_FUNCTION] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [ORG_CODE_FUNCTION] end,
  [PARENT_OFFICE] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [PARENT_OFFICE] end,
  [REGISTRATION_NUMBER] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [REGISTRATION_NUMBER] end,
  [SUBBRANCH] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [SUBBRANCH] end,
  [WEB_SITE] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [WEB_SITE] end,
  [YEAR_OF_INCORPORATION] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [YEAR_OF_INCORPORATION] end,
  [NATURE_OF_BUSINESS] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [NATURE_OF_BUSINESS] end,
  [ORGANIZATION_INDUSTRY_CODE] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [ORGANIZATION_INDUSTRY_CODE] end,
  [REGISTRATION_DATE] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [REGISTRATION_DATE] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_CORP_HIST]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[PARTY_CORP_HIST] set
  [BRANCH] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [BRANCH] end,
  [CURRENCY] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [CURRENCY] end,
  [LOGO] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [LOGO] end,
  [NET_WORTH] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [NET_WORTH] end,
  [NUMBER_OF_EMPLOYES] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [NUMBER_OF_EMPLOYES] end,
  [ORG_CODE] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [ORG_CODE] end,
  [ORG_CODE_FUNCTION] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [ORG_CODE_FUNCTION] end,
  [PARENT_OFFICE] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [PARENT_OFFICE] end,
  [REGISTRATION_NUMBER] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [REGISTRATION_NUMBER] end,
  [SUBBRANCH] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [SUBBRANCH] end,
  [WEB_SITE] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [WEB_SITE] end,
  [YEAR_OF_INCORPORATION] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [YEAR_OF_INCORPORATION] end,
  [NATURE_OF_BUSINESS] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [NATURE_OF_BUSINESS] end,
  [ORGANIZATION_INDUSTRY_CODE] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [ORGANIZATION_INDUSTRY_CODE] end,
  [REGISTRATION_DATE] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [REGISTRATION_DATE] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_CORP_HIST]', @param2=@primarykey_text   End
end 
end 
