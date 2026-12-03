-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboPARTY

create procedure [sp_MSupd_dboPARTY]
  @c1 varchar(12) = NULL,
  @c2 varchar(1) = NULL,
  @c3 varchar(30) = NULL,
  @c4 varchar(30) = NULL,
  @c5 varchar(30) = NULL,
  @c6 varchar(30) = NULL,
  @c7 varchar(25) = NULL,
  @c8 varchar(25) = NULL,
  @c9 varchar(25) = NULL,
  @c10 varchar(16) = NULL,
  @c11 varchar(12) = NULL,
  @c12 varchar(40) = NULL,
  @c13 varchar(90) = NULL,
  @c14 varchar(25) = NULL,
  @c15 varchar(25) = NULL,
  @c16 varchar(25) = NULL,
  @c17 char(1) = NULL,
  @c18 char(1) = NULL,
  @c19 varchar(25) = NULL,
  @c20 char(1) = NULL,
  @c21 char(1) = NULL,
  @c22 varchar(12) = NULL,
  @c23 varchar(255) = NULL,
  @c24 varchar(25) = NULL,
  @c25 char(1) = NULL,
  @c26 float = NULL,
  @c27 float = NULL,
  @c28 varchar(25) = NULL,
  @c29 varchar(25) = NULL,
  @c30 varchar(25) = NULL,
  @c31 varchar(255) = NULL,
  @c32 float = NULL,
  @c33 float = NULL,
  @c34 float = NULL,
  @c35 float = NULL,
  @c36 varchar(25) = NULL,
  @c37 varchar(25) = NULL,
  @c38 varchar(25) = NULL,
  @c39 varchar(90) = NULL,
  @c40 varchar(25) = NULL,
  @c41 varchar(25) = NULL,
  @c42 varchar(25) = NULL,
  @c43 float = NULL,
  @c44 float = NULL,
  @c45 float = NULL,
  @c46 float = NULL,
  @c47 varchar(16) = NULL,
  @c48 varchar(25) = NULL,
  @c49 varchar(25) = NULL,
  @c50 varchar(40) = NULL,
  @c51 varchar(12) = NULL,
  @c52 varchar(25) = NULL,
  @c53 varchar(25) = NULL,
  @c54 varchar(12) = NULL,
  @c55 varchar(30) = NULL,
  @c56 numeric(4,0) = NULL,
  @c57 char(1) = NULL,
  @c58 varchar(25) = NULL,
  @c59 varchar(25) = NULL,
  @c60 varchar(25) = NULL,
  @c61 varchar(25) = NULL,
  @c62 char(1) = NULL,
  @c63 varchar(25) = NULL,
  @c64 varchar(25) = NULL,
  @c65 varchar(12) = NULL,
  @c66 varchar(255) = NULL,
  @c67 varchar(255) = NULL,
  @c68 varchar(255) = NULL,
  @c69 varchar(255) = NULL,
  @c70 varchar(255) = NULL,
  @c71 datetime2(0) = NULL,
  @c72 datetime2(0) = NULL,
  @c73 datetime2(0) = NULL,
  @c74 datetime2(0) = NULL,
  @pkc1 varchar(12) = NULL,
  @bitmap binary(10)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[PARTY] set
  [PARTYID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [PARTYID] end,
  [TYPE] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [TYPE] end,
  [LAST_NAME] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [LAST_NAME] end,
  [FIRST_NAME] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [FIRST_NAME] end,
  [MIDDLE_NAME] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [MIDDLE_NAME] end,
  [NICK_NAME] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [NICK_NAME] end,
  [PREFIX] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [PREFIX] end,
  [SUFFIX] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [SUFFIX] end,
  [DOMICILE_COUNTRY] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [DOMICILE_COUNTRY] end,
  [REASON_FOR_TERM] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [REASON_FOR_TERM] end,
  [BANK_CODE] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [BANK_CODE] end,
  [AC_NUMBER] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [AC_NUMBER] end,
  [FULL_NAME] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [FULL_NAME] end,
  [NATIONALITY] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [NATIONALITY] end,
  [LICENSED_COUNTRY] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [LICENSED_COUNTRY] end,
  [SOURCE_OF_LEAD] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [SOURCE_OF_LEAD] end,
  [SEX] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [SEX] end,
  [MARITAL_STATUS] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [MARITAL_STATUS] end,
  [OVERALL_RATING] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [OVERALL_RATING] end,
  [LIA] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [LIA] end,
  [NTU] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [NTU] end,
  [INTRODUCING_AGENT] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [INTRODUCING_AGENT] end,
  [REFERRAL_INFO] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [REFERRAL_INFO] end,
  [CAMPAIGN] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [CAMPAIGN] end,
  [SMOKER] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [SMOKER] end,
  [HEIGHT] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [HEIGHT] end,
  [WEIGHT] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [WEIGHT] end,
  [RELIGION] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [RELIGION] end,
  [EDUCATION_CODE] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [EDUCATION_CODE] end,
  [HIGHEST_EDUCATION] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [HIGHEST_EDUCATION] end,
  [EXT_ID] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [EXT_ID] end,
  [NUMBER_OF_DEPENDENTS] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [NUMBER_OF_DEPENDENTS] end,
  [NUMBER_OF_DEP_SP] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [NUMBER_OF_DEP_SP] end,
  [NUMBER_OF_CHILDREN] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [NUMBER_OF_CHILDREN] end,
  [NUMBER_OF_DEP_OTH] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [NUMBER_OF_DEP_OTH] end,
  [RESIDENCE_TYPE] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [RESIDENCE_TYPE] end,
  [RESIDENCE_STATUS] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [RESIDENCE_STATUS] end,
  [EMPLOYER] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [EMPLOYER] end,
  [DEPARTMENT_NAME] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [DEPARTMENT_NAME] end,
  [PAYROLL_ID] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [PAYROLL_ID] end,
  [ANNUAL_INCOME_GROUP_CODE] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [ANNUAL_INCOME_GROUP_CODE] end,
  [NET_WORTH_GROUP_CODE] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [NET_WORTH_GROUP_CODE] end,
  [GROSS_MON_SAL] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [GROSS_MON_SAL] end,
  [GROSS_ANNUAL_INCOME] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [GROSS_ANNUAL_INCOME] end,
  [GROSS_ANNUAL_DISPOSABLE_INCOME] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [GROSS_ANNUAL_DISPOSABLE_INCOME] end,
  [NET_WORTH] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [NET_WORTH] end,
  [METHOD_OF_PAYMENT] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [METHOD_OF_PAYMENT] end,
  [CURRENCY_FOR_INCOME] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [CURRENCY_FOR_INCOME] end,
  [TAX_BRACKET_CODE] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [TAX_BRACKET_CODE] end,
  [DRW_BANK_BRANCH] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [DRW_BANK_BRANCH] end,
  [SERVISING_AGENT] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [SERVISING_AGENT] end,
  [ORGANIZATION_INDUSTRY_CODE] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [ORGANIZATION_INDUSTRY_CODE] end,
  [INDUSTRY_CODE] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [INDUSTRY_CODE] end,
  [IMMEDIATE_SUP] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IMMEDIATE_SUP] end,
  [UPDATED_BY] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [UPDATED_BY] end,
  [LAST_MVMT_NO] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [LAST_MVMT_NO] end,
  [VIP_FLAG] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [VIP_FLAG] end,
  [DISTRIBUTION_OUTLET_TYPE] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [DISTRIBUTION_OUTLET_TYPE] end,
  [COMMISSION_CATEGORY] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [COMMISSION_CATEGORY] end,
  [OVERRIDER_CATEGORY] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [OVERRIDER_CATEGORY] end,
  [STATEMENT_OF_ACCOUNT_FREQUENCY] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [STATEMENT_OF_ACCOUNT_FREQUENCY] end,
  [BAD_NAMES] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [BAD_NAMES] end,
  [PASSPORT] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [PASSPORT] end,
  [REGISTRATION_NUMBER] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [REGISTRATION_NUMBER] end,
  [HOUSE_HOLD] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [HOUSE_HOLD] end,
  [CONTACT_NAME] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [CONTACT_NAME] end,
  [NATURALID] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [NATURALID] end,
  [PHONE] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [PHONE] end,
  [ROLE] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [ROLE] end,
  [REASON_UPDATE] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [REASON_UPDATE] end,
  [REG_OR_DOB_DT] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [REG_OR_DOB_DT] end,
  [TERMINATION_DATE] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [TERMINATION_DATE] end,
  [INTRODUCTION_DATE] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [INTRODUCTION_DATE] end,
  [DATE_LAST_UPDATED] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [DATE_LAST_UPDATED] end   where [PARTYID] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[PARTY] set
  [TYPE] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [TYPE] end,
  [LAST_NAME] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [LAST_NAME] end,
  [FIRST_NAME] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [FIRST_NAME] end,
  [MIDDLE_NAME] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [MIDDLE_NAME] end,
  [NICK_NAME] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [NICK_NAME] end,
  [PREFIX] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [PREFIX] end,
  [SUFFIX] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [SUFFIX] end,
  [DOMICILE_COUNTRY] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [DOMICILE_COUNTRY] end,
  [REASON_FOR_TERM] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [REASON_FOR_TERM] end,
  [BANK_CODE] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [BANK_CODE] end,
  [AC_NUMBER] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [AC_NUMBER] end,
  [FULL_NAME] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [FULL_NAME] end,
  [NATIONALITY] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [NATIONALITY] end,
  [LICENSED_COUNTRY] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [LICENSED_COUNTRY] end,
  [SOURCE_OF_LEAD] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [SOURCE_OF_LEAD] end,
  [SEX] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [SEX] end,
  [MARITAL_STATUS] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [MARITAL_STATUS] end,
  [OVERALL_RATING] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [OVERALL_RATING] end,
  [LIA] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [LIA] end,
  [NTU] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [NTU] end,
  [INTRODUCING_AGENT] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [INTRODUCING_AGENT] end,
  [REFERRAL_INFO] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [REFERRAL_INFO] end,
  [CAMPAIGN] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [CAMPAIGN] end,
  [SMOKER] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [SMOKER] end,
  [HEIGHT] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [HEIGHT] end,
  [WEIGHT] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [WEIGHT] end,
  [RELIGION] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [RELIGION] end,
  [EDUCATION_CODE] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [EDUCATION_CODE] end,
  [HIGHEST_EDUCATION] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [HIGHEST_EDUCATION] end,
  [EXT_ID] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [EXT_ID] end,
  [NUMBER_OF_DEPENDENTS] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [NUMBER_OF_DEPENDENTS] end,
  [NUMBER_OF_DEP_SP] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [NUMBER_OF_DEP_SP] end,
  [NUMBER_OF_CHILDREN] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [NUMBER_OF_CHILDREN] end,
  [NUMBER_OF_DEP_OTH] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [NUMBER_OF_DEP_OTH] end,
  [RESIDENCE_TYPE] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [RESIDENCE_TYPE] end,
  [RESIDENCE_STATUS] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [RESIDENCE_STATUS] end,
  [EMPLOYER] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [EMPLOYER] end,
  [DEPARTMENT_NAME] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [DEPARTMENT_NAME] end,
  [PAYROLL_ID] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [PAYROLL_ID] end,
  [ANNUAL_INCOME_GROUP_CODE] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [ANNUAL_INCOME_GROUP_CODE] end,
  [NET_WORTH_GROUP_CODE] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [NET_WORTH_GROUP_CODE] end,
  [GROSS_MON_SAL] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [GROSS_MON_SAL] end,
  [GROSS_ANNUAL_INCOME] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [GROSS_ANNUAL_INCOME] end,
  [GROSS_ANNUAL_DISPOSABLE_INCOME] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [GROSS_ANNUAL_DISPOSABLE_INCOME] end,
  [NET_WORTH] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [NET_WORTH] end,
  [METHOD_OF_PAYMENT] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [METHOD_OF_PAYMENT] end,
  [CURRENCY_FOR_INCOME] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [CURRENCY_FOR_INCOME] end,
  [TAX_BRACKET_CODE] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [TAX_BRACKET_CODE] end,
  [DRW_BANK_BRANCH] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [DRW_BANK_BRANCH] end,
  [SERVISING_AGENT] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [SERVISING_AGENT] end,
  [ORGANIZATION_INDUSTRY_CODE] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [ORGANIZATION_INDUSTRY_CODE] end,
  [INDUSTRY_CODE] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [INDUSTRY_CODE] end,
  [IMMEDIATE_SUP] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IMMEDIATE_SUP] end,
  [UPDATED_BY] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [UPDATED_BY] end,
  [LAST_MVMT_NO] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [LAST_MVMT_NO] end,
  [VIP_FLAG] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [VIP_FLAG] end,
  [DISTRIBUTION_OUTLET_TYPE] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [DISTRIBUTION_OUTLET_TYPE] end,
  [COMMISSION_CATEGORY] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [COMMISSION_CATEGORY] end,
  [OVERRIDER_CATEGORY] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [OVERRIDER_CATEGORY] end,
  [STATEMENT_OF_ACCOUNT_FREQUENCY] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [STATEMENT_OF_ACCOUNT_FREQUENCY] end,
  [BAD_NAMES] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [BAD_NAMES] end,
  [PASSPORT] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [PASSPORT] end,
  [REGISTRATION_NUMBER] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [REGISTRATION_NUMBER] end,
  [HOUSE_HOLD] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [HOUSE_HOLD] end,
  [CONTACT_NAME] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [CONTACT_NAME] end,
  [NATURALID] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [NATURALID] end,
  [PHONE] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [PHONE] end,
  [ROLE] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [ROLE] end,
  [REASON_UPDATE] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [REASON_UPDATE] end,
  [REG_OR_DOB_DT] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [REG_OR_DOB_DT] end,
  [TERMINATION_DATE] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [TERMINATION_DATE] end,
  [INTRODUCTION_DATE] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [INTRODUCTION_DATE] end,
  [DATE_LAST_UPDATED] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [DATE_LAST_UPDATED] end   where [PARTYID] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY]', @param2=@primarykey_text   End
end 
end 
