-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboPARTY_FINANCE_HIST

create procedure [sp_MSupd_dboPARTY_FINANCE_HIST]
  @c1 varchar(12) = NULL,
  @c2 numeric(4,0) = NULL,
  @c3 float = NULL,
  @c4 float = NULL,
  @c5 float = NULL,
  @c6 float = NULL,
  @c7 float = NULL,
  @c8 float = NULL,
  @c9 char(1) = NULL,
  @c10 float = NULL,
  @c11 float = NULL,
  @c12 varchar(40) = NULL,
  @c13 varchar(16) = NULL,
  @c14 varchar(16) = NULL,
  @c15 varchar(16) = NULL,
  @c16 varchar(16) = NULL,
  @pkc1 varchar(12) = NULL,
  @pkc2 numeric(4,0) = NULL,
  @bitmap binary(2)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2)  begin 
update [FGEN_SG].[PARTY_FINANCE_HIST] set
  [PARTYID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [PARTYID] end,
  [SCN] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [SCN] end,
  [EST_GROSS_ANNUAL_OTHER_INCOME] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [EST_GROSS_ANNUAL_OTHER_INCOME] end,
  [EST_NET_WORTH] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [EST_NET_WORTH] end,
  [EST_TOTAL_LIABILITIES] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [EST_TOTAL_LIABILITIES] end,
  [GROSS_ANNUAL_DISPOSABLE_INCOME] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [GROSS_ANNUAL_DISPOSABLE_INCOME] end,
  [GROSS_ANNUAL_INCOME] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [GROSS_ANNUAL_INCOME] end,
  [GROSS_MON_SAL] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [GROSS_MON_SAL] end,
  [INCOME_INFO_FROM_PARTY] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [INCOME_INFO_FROM_PARTY] end,
  [NET_INCOME_AMT] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [NET_INCOME_AMT] end,
  [NET_SAVINGS_AMT] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [NET_SAVINGS_AMT] end,
  [TAX_OFFICE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [TAX_OFFICE] end,
  [ANNUAL_INCOME_GROUP_CODE] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [ANNUAL_INCOME_GROUP_CODE] end,
  [CURRENCY_FOR_INCOME] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [CURRENCY_FOR_INCOME] end,
  [NET_WORTH_GROUP_CODE] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [NET_WORTH_GROUP_CODE] end,
  [TAX_BRACKET_CODE] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [TAX_BRACKET_CODE] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_FINANCE_HIST]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[PARTY_FINANCE_HIST] set
  [EST_GROSS_ANNUAL_OTHER_INCOME] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [EST_GROSS_ANNUAL_OTHER_INCOME] end,
  [EST_NET_WORTH] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [EST_NET_WORTH] end,
  [EST_TOTAL_LIABILITIES] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [EST_TOTAL_LIABILITIES] end,
  [GROSS_ANNUAL_DISPOSABLE_INCOME] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [GROSS_ANNUAL_DISPOSABLE_INCOME] end,
  [GROSS_ANNUAL_INCOME] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [GROSS_ANNUAL_INCOME] end,
  [GROSS_MON_SAL] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [GROSS_MON_SAL] end,
  [INCOME_INFO_FROM_PARTY] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [INCOME_INFO_FROM_PARTY] end,
  [NET_INCOME_AMT] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [NET_INCOME_AMT] end,
  [NET_SAVINGS_AMT] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [NET_SAVINGS_AMT] end,
  [TAX_OFFICE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [TAX_OFFICE] end,
  [ANNUAL_INCOME_GROUP_CODE] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [ANNUAL_INCOME_GROUP_CODE] end,
  [CURRENCY_FOR_INCOME] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [CURRENCY_FOR_INCOME] end,
  [NET_WORTH_GROUP_CODE] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [NET_WORTH_GROUP_CODE] end,
  [TAX_BRACKET_CODE] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [TAX_BRACKET_CODE] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_FINANCE_HIST]', @param2=@primarykey_text   End
end 
end 
