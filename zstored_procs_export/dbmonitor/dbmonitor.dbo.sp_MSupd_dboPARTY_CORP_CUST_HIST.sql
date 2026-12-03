-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboPARTY_CORP_CUST_HIST

create procedure [sp_MSupd_dboPARTY_CORP_CUST_HIST]
  @c1 varchar(12) = NULL,
  @c2 numeric(4,0) = NULL,
  @c3 varchar(40) = NULL,
  @c4 varchar(12) = NULL,
  @c5 numeric(8,2) = NULL,
  @c6 numeric(8,2) = NULL,
  @c7 varchar(40) = NULL,
  @c8 varchar(12) = NULL,
  @c9 varchar(12) = NULL,
  @c10 varchar(40) = NULL,
  @c11 varchar(16) = NULL,
  @c12 varchar(1) = NULL,
  @c13 datetime2(0) = NULL,
  @pkc1 varchar(12) = NULL,
  @pkc2 numeric(4,0) = NULL,
  @bitmap binary(2)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2)  begin 
update [FGEN_SG].[PARTY_CORP_CUST_HIST] set
  [PARTYID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [PARTYID] end,
  [SCN] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [SCN] end,
  [ANNUAL_REVENUES] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [ANNUAL_REVENUES] end,
  [INTRODUCING_AGENT] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [INTRODUCING_AGENT] end,
  [NUMBER_OF_BRANCHES] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [NUMBER_OF_BRANCHES] end,
  [NUMBER_OF_EMPLOYEES] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [NUMBER_OF_EMPLOYEES] end,
  [PROFIT_LAST_YEAR] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [PROFIT_LAST_YEAR] end,
  [SERVICING_AGENT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [SERVICING_AGENT] end,
  [SERVICING_STAFF] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [SERVICING_STAFF] end,
  [TAX_OFFICE] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [TAX_OFFICE] end,
  [TAX_BRACKET_CODE] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [TAX_BRACKET_CODE] end,
  [VIP] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [VIP] end,
  [INTRODUCTION_DATE] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [INTRODUCTION_DATE] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_CORP_CUST_HIST]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[PARTY_CORP_CUST_HIST] set
  [ANNUAL_REVENUES] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [ANNUAL_REVENUES] end,
  [INTRODUCING_AGENT] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [INTRODUCING_AGENT] end,
  [NUMBER_OF_BRANCHES] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [NUMBER_OF_BRANCHES] end,
  [NUMBER_OF_EMPLOYEES] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [NUMBER_OF_EMPLOYEES] end,
  [PROFIT_LAST_YEAR] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [PROFIT_LAST_YEAR] end,
  [SERVICING_AGENT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [SERVICING_AGENT] end,
  [SERVICING_STAFF] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [SERVICING_STAFF] end,
  [TAX_OFFICE] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [TAX_OFFICE] end,
  [TAX_BRACKET_CODE] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [TAX_BRACKET_CODE] end,
  [VIP] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [VIP] end,
  [INTRODUCTION_DATE] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [INTRODUCTION_DATE] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_CORP_CUST_HIST]', @param2=@primarykey_text   End
end 
end 
