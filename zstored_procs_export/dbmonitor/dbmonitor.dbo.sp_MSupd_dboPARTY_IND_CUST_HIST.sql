-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboPARTY_IND_CUST_HIST

create procedure [sp_MSupd_dboPARTY_IND_CUST_HIST]
  @c1 varchar(12) = NULL,
  @c2 numeric(4,0) = NULL,
  @c3 char(1) = NULL,
  @c4 varchar(25) = NULL,
  @c5 varchar(90) = NULL,
  @c6 varchar(16) = NULL,
  @c7 varchar(16) = NULL,
  @c8 varchar(25) = NULL,
  @c9 varchar(25) = NULL,
  @c10 varchar(12) = NULL,
  @c11 varchar(12) = NULL,
  @c12 char(1) = NULL,
  @c13 char(1) = NULL,
  @c14 char(1) = NULL,
  @c15 varchar(255) = NULL,
  @c16 float = NULL,
  @c17 float = NULL,
  @c18 char(1) = NULL,
  @c19 char(1) = NULL,
  @c20 varchar(255) = NULL,
  @c21 varchar(12) = NULL,
  @c22 varchar(12) = NULL,
  @c23 varchar(25) = NULL,
  @c24 varchar(16) = NULL,
  @c25 varchar(16) = NULL,
  @c26 varchar(16) = NULL,
  @c27 varchar(16) = NULL,
  @c28 varchar(16) = NULL,
  @c29 varchar(16) = NULL,
  @c30 varchar(16) = NULL,
  @c31 varchar(16) = NULL,
  @c32 varchar(16) = NULL,
  @c33 varchar(16) = NULL,
  @c34 varchar(16) = NULL,
  @c35 varchar(16) = NULL,
  @c36 varchar(16) = NULL,
  @c37 varchar(16) = NULL,
  @c38 varchar(16) = NULL,
  @c39 varchar(16) = NULL,
  @c40 varchar(16) = NULL,
  @c41 varchar(16) = NULL,
  @c42 varchar(16) = NULL,
  @c43 varchar(16) = NULL,
  @c44 varchar(16) = NULL,
  @c45 varchar(16) = NULL,
  @c46 varchar(16) = NULL,
  @c47 varchar(16) = NULL,
  @c48 varchar(16) = NULL,
  @c49 varchar(16) = NULL,
  @c50 datetime2(0) = NULL,
  @c51 datetime2(0) = NULL,
  @c52 datetime2(0) = NULL,
  @c53 datetime2(0) = NULL,
  @c54 datetime2(0) = NULL,
  @c55 datetime2(0) = NULL,
  @pkc1 varchar(12) = NULL,
  @pkc2 numeric(4,0) = NULL,
  @bitmap binary(7)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2)  begin 
update [FGEN_SG].[PARTY_IND_CUST_HIST] set
  [PARTYID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [PARTYID] end,
  [SCN] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [SCN] end,
  [AGE_ADMITTED] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [AGE_ADMITTED] end,
  [DEPARTMENT_ID] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [DEPARTMENT_ID] end,
  [DEPARTMENT_NAME] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [DEPARTMENT_NAME] end,
  [DRIVING_LICENSE_COUNTRY] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [DRIVING_LICENSE_COUNTRY] end,
  [DRIVING_LICENSE_STATE] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [DRIVING_LICENSE_STATE] end,
  [HEIGHT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [HEIGHT] end,
  [HIGHEST_EDUCATION] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [HIGHEST_EDUCATION] end,
  [HOUSEHOLD_ID] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [HOUSEHOLD_ID] end,
  [INTRODUCING_AGENT] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [INTRODUCING_AGENT] end,
  [IS_SALES_STAFF] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IS_SALES_STAFF] end,
  [IS_VIP] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IS_VIP] end,
  [LIA] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [LIA] end,
  [LIA_REASON] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [LIA_REASON] end,
  [NO_OF_CHILDREN] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [NO_OF_CHILDREN] end,
  [NO_OF_DEPENDENTS] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [NO_OF_DEPENDENTS] end,
  [NTU] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [NTU] end,
  [RESTRICTION_INDICATOR] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [RESTRICTION_INDICATOR] end,
  [RESTRICTION_REASON] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [RESTRICTION_REASON] end,
  [SERVICING_STAFF] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [SERVICING_STAFF] end,
  [SERVISING_AGENT] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [SERVISING_AGENT] end,
  [WEIGHT] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [WEIGHT] end,
  [ADDRESS_FOR_CORRESPONDENCE] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [ADDRESS_FOR_CORRESPONDENCE] end,
  [BIRTH_CITY] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [BIRTH_CITY] end,
  [BIRTH_COUNTRY] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [BIRTH_COUNTRY] end,
  [BIRTH_STATE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [BIRTH_STATE] end,
  [EDUCATION] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [EDUCATION] end,
  [EMAIL_FOR_NOTIFICATION] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [EMAIL_FOR_NOTIFICATION] end,
  [INSURANCE_NEEDS1] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [INSURANCE_NEEDS1] end,
  [INSURANCE_NEEDS2] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [INSURANCE_NEEDS2] end,
  [INSURANCE_NEEDS3] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [INSURANCE_NEEDS3] end,
  [LANGUAGE1] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [LANGUAGE1] end,
  [LANGUAGE2] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [LANGUAGE2] end,
  [LANGUAGE3] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [LANGUAGE3] end,
  [MOTHERTONGUE] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [MOTHERTONGUE] end,
  [OVERALL_RATING] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [OVERALL_RATING] end,
  [PHONE_FOR_COMMUNICATION] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [PHONE_FOR_COMMUNICATION] end,
  [RACE] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [RACE] end,
  [RELIGION] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [RELIGION] end,
  [RESIDENCE_STATUS] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [RESIDENCE_STATUS] end,
  [RESIDENCE_TYPE] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [RESIDENCE_TYPE] end,
  [SOURCE_OF_LEAD] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [SOURCE_OF_LEAD] end,
  [TYPE_OF_WEEKLY_OFF_DAY1] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [TYPE_OF_WEEKLY_OFF_DAY1] end,
  [TYPE_OF_WEELY_OFF_DAY2] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [TYPE_OF_WEELY_OFF_DAY2] end,
  [UOM_HEIGHT] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [UOM_HEIGHT] end,
  [UOM_WEIGHT] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [UOM_WEIGHT] end,
  [WEEKLY_OFF_DAY1] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [WEEKLY_OFF_DAY1] end,
  [WEEKLY_OFF_DAY2] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [WEEKLY_OFF_DAY2] end,
  [EST_MORTALITY_DATE] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [EST_MORTALITY_DATE] end,
  [EST_RETIREMENT_DATE] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [EST_RETIREMENT_DATE] end,
  [INTRODUCTION_DATE] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [INTRODUCTION_DATE] end,
  [TERMINATION_DATE] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [TERMINATION_DATE] end,
  [WEDDING_DATE] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [WEDDING_DATE] end,
  [LAST_RATED_DT] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [LAST_RATED_DT] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_IND_CUST_HIST]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[PARTY_IND_CUST_HIST] set
  [AGE_ADMITTED] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [AGE_ADMITTED] end,
  [DEPARTMENT_ID] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [DEPARTMENT_ID] end,
  [DEPARTMENT_NAME] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [DEPARTMENT_NAME] end,
  [DRIVING_LICENSE_COUNTRY] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [DRIVING_LICENSE_COUNTRY] end,
  [DRIVING_LICENSE_STATE] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [DRIVING_LICENSE_STATE] end,
  [HEIGHT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [HEIGHT] end,
  [HIGHEST_EDUCATION] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [HIGHEST_EDUCATION] end,
  [HOUSEHOLD_ID] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [HOUSEHOLD_ID] end,
  [INTRODUCING_AGENT] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [INTRODUCING_AGENT] end,
  [IS_SALES_STAFF] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IS_SALES_STAFF] end,
  [IS_VIP] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IS_VIP] end,
  [LIA] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [LIA] end,
  [LIA_REASON] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [LIA_REASON] end,
  [NO_OF_CHILDREN] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [NO_OF_CHILDREN] end,
  [NO_OF_DEPENDENTS] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [NO_OF_DEPENDENTS] end,
  [NTU] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [NTU] end,
  [RESTRICTION_INDICATOR] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [RESTRICTION_INDICATOR] end,
  [RESTRICTION_REASON] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [RESTRICTION_REASON] end,
  [SERVICING_STAFF] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [SERVICING_STAFF] end,
  [SERVISING_AGENT] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [SERVISING_AGENT] end,
  [WEIGHT] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [WEIGHT] end,
  [ADDRESS_FOR_CORRESPONDENCE] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [ADDRESS_FOR_CORRESPONDENCE] end,
  [BIRTH_CITY] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [BIRTH_CITY] end,
  [BIRTH_COUNTRY] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [BIRTH_COUNTRY] end,
  [BIRTH_STATE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [BIRTH_STATE] end,
  [EDUCATION] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [EDUCATION] end,
  [EMAIL_FOR_NOTIFICATION] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [EMAIL_FOR_NOTIFICATION] end,
  [INSURANCE_NEEDS1] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [INSURANCE_NEEDS1] end,
  [INSURANCE_NEEDS2] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [INSURANCE_NEEDS2] end,
  [INSURANCE_NEEDS3] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [INSURANCE_NEEDS3] end,
  [LANGUAGE1] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [LANGUAGE1] end,
  [LANGUAGE2] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [LANGUAGE2] end,
  [LANGUAGE3] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [LANGUAGE3] end,
  [MOTHERTONGUE] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [MOTHERTONGUE] end,
  [OVERALL_RATING] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [OVERALL_RATING] end,
  [PHONE_FOR_COMMUNICATION] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [PHONE_FOR_COMMUNICATION] end,
  [RACE] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [RACE] end,
  [RELIGION] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [RELIGION] end,
  [RESIDENCE_STATUS] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [RESIDENCE_STATUS] end,
  [RESIDENCE_TYPE] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [RESIDENCE_TYPE] end,
  [SOURCE_OF_LEAD] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [SOURCE_OF_LEAD] end,
  [TYPE_OF_WEEKLY_OFF_DAY1] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [TYPE_OF_WEEKLY_OFF_DAY1] end,
  [TYPE_OF_WEELY_OFF_DAY2] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [TYPE_OF_WEELY_OFF_DAY2] end,
  [UOM_HEIGHT] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [UOM_HEIGHT] end,
  [UOM_WEIGHT] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [UOM_WEIGHT] end,
  [WEEKLY_OFF_DAY1] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [WEEKLY_OFF_DAY1] end,
  [WEEKLY_OFF_DAY2] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [WEEKLY_OFF_DAY2] end,
  [EST_MORTALITY_DATE] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [EST_MORTALITY_DATE] end,
  [EST_RETIREMENT_DATE] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [EST_RETIREMENT_DATE] end,
  [INTRODUCTION_DATE] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [INTRODUCTION_DATE] end,
  [TERMINATION_DATE] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [TERMINATION_DATE] end,
  [WEDDING_DATE] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [WEDDING_DATE] end,
  [LAST_RATED_DT] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [LAST_RATED_DT] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_IND_CUST_HIST]', @param2=@primarykey_text   End
end 
end 
