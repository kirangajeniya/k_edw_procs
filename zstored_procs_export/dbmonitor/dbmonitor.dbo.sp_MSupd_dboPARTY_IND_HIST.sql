-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboPARTY_IND_HIST

create procedure [sp_MSupd_dboPARTY_IND_HIST]
  @c1 varchar(12) = NULL,
  @c2 numeric(4,0) = NULL,
  @c3 varchar(16) = NULL,
  @c4 char(1) = NULL,
  @c5 varchar(25) = NULL,
  @c6 varchar(25) = NULL,
  @c7 varchar(16) = NULL,
  @c8 varchar(16) = NULL,
  @c9 char(1) = NULL,
  @c10 float = NULL,
  @c11 char(1) = NULL,
  @c12 float = NULL,
  @c13 float = NULL,
  @c14 float = NULL,
  @c15 float = NULL,
  @c16 varchar(10) = NULL,
  @c17 char(1) = NULL,
  @c18 char(1) = NULL,
  @c19 varchar(12) = NULL,
  @c20 varchar(90) = NULL,
  @c21 varchar(12) = NULL,
  @c22 char(1) = NULL,
  @c23 float = NULL,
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
  @c38 varbinary(max) = NULL,
  @c39 varbinary(max) = NULL,
  @c40 varchar(255) = NULL,
  @c41 numeric(3,0) = NULL,
  @c42 char(1) = NULL,
  @c43 datetime2(0) = NULL,
  @c44 datetime2(0) = NULL,
  @c45 datetime2(0) = NULL,
  @c46 datetime2(0) = NULL,
  @c47 datetime2(0) = NULL,
  @c48 datetime2(0) = NULL,
  @c49 datetime2(0) = NULL,
  @pkc1 varchar(12) = NULL,
  @pkc2 numeric(4,0) = NULL,
  @bitmap binary(7)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2)  begin 
update [FGEN_SG].[PARTY_IND_HIST] set
  [PARTYID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [PARTYID] end,
  [SCN] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [SCN] end,
  [SEX] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [SEX] end,
  [AGE_ADMITTED] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [AGE_ADMITTED] end,
  [BIRTH_JURISDICTION] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [BIRTH_JURISDICTION] end,
  [CAR_NUMBER] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [CAR_NUMBER] end,
  [DRIVERS_LICENSE_COUNTRY] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [DRIVERS_LICENSE_COUNTRY] end,
  [DRIVERS_LICENSE_STATE] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [DRIVERS_LICENSE_STATE] end,
  [HEAD_IND] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [HEAD_IND] end,
  [HEIGHT] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [HEIGHT] end,
  [MARITAL_STATUS] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [MARITAL_STATUS] end,
  [NUMBER_OF_CHILDREN] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [NUMBER_OF_CHILDREN] end,
  [NUMBER_OF_DEPENDENTS] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [NUMBER_OF_DEPENDENTS] end,
  [NUMBER_OF_DEP_OTH] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [NUMBER_OF_DEP_OTH] end,
  [NUMBER_OF_DEP_SP] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [NUMBER_OF_DEP_SP] end,
  [PREFERRED_COMMUNICATION] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [PREFERRED_COMMUNICATION] end,
  [SALES_STAFF] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [SALES_STAFF] end,
  [SMOKER] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [SMOKER] end,
  [SPOUSE] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [SPOUSE] end,
  [SPOUSE_NAME] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [SPOUSE_NAME] end,
  [SUPERVISOR] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [SUPERVISOR] end,
  [VIP] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [VIP] end,
  [WEIGHT] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [WEIGHT] end,
  [BIRTH_CITY] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [BIRTH_CITY] end,
  [BIRTH_COUNTRY] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [BIRTH_COUNTRY] end,
  [DOMICILE_COUNTRY] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [DOMICILE_COUNTRY] end,
  [EDUCATION_CODE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [EDUCATION_CODE] end,
  [HEIGHT_UOM] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [HEIGHT_UOM] end,
  [MOTHER_TONGUE] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [MOTHER_TONGUE] end,
  [NATIONALITY] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [NATIONALITY] end,
  [QUALIFICATION] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [QUALIFICATION] end,
  [RACE_CODE] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [RACE_CODE] end,
  [RELIGION_CODE] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [RELIGION_CODE] end,
  [RESIDENCE_STATUS] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [RESIDENCE_STATUS] end,
  [RESIDENCE_TYPE] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [RESIDENCE_TYPE] end,
  [WEIGHT_UOM] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [WEIGHT_UOM] end,
  [OVERALL_RATE_CATG] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [OVERALL_RATE_CATG] end,
  [SIGNATURE] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [SIGNATURE] end,
  [PHOTOGRAPH] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [PHOTOGRAPH] end,
  [LAST_CONTACT_REMARKS] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [LAST_CONTACT_REMARKS] end,
  [CONTACT_CLIENT_ATTEMPTS] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [CONTACT_CLIENT_ATTEMPTS] end,
  [UNION_MEMBER] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [UNION_MEMBER] end,
  [DOB] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [DOB] end,
  [BEST_TIME_TO_CALL_FROM] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [BEST_TIME_TO_CALL_FROM] end,
  [BEST_TIME_TO_CALL_TO] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [BEST_TIME_TO_CALL_TO] end,
  [LAST_MEDICAL_DATE] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [LAST_MEDICAL_DATE] end,
  [VISA_EXPIRY_DATE] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [VISA_EXPIRY_DATE] end,
  [WEDDING_DATE] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [WEDDING_DATE] end,
  [CONTACTED_CLIENT_LAST_DATE] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [CONTACTED_CLIENT_LAST_DATE] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_IND_HIST]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[PARTY_IND_HIST] set
  [SEX] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [SEX] end,
  [AGE_ADMITTED] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [AGE_ADMITTED] end,
  [BIRTH_JURISDICTION] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [BIRTH_JURISDICTION] end,
  [CAR_NUMBER] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [CAR_NUMBER] end,
  [DRIVERS_LICENSE_COUNTRY] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [DRIVERS_LICENSE_COUNTRY] end,
  [DRIVERS_LICENSE_STATE] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [DRIVERS_LICENSE_STATE] end,
  [HEAD_IND] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [HEAD_IND] end,
  [HEIGHT] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [HEIGHT] end,
  [MARITAL_STATUS] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [MARITAL_STATUS] end,
  [NUMBER_OF_CHILDREN] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [NUMBER_OF_CHILDREN] end,
  [NUMBER_OF_DEPENDENTS] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [NUMBER_OF_DEPENDENTS] end,
  [NUMBER_OF_DEP_OTH] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [NUMBER_OF_DEP_OTH] end,
  [NUMBER_OF_DEP_SP] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [NUMBER_OF_DEP_SP] end,
  [PREFERRED_COMMUNICATION] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [PREFERRED_COMMUNICATION] end,
  [SALES_STAFF] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [SALES_STAFF] end,
  [SMOKER] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [SMOKER] end,
  [SPOUSE] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [SPOUSE] end,
  [SPOUSE_NAME] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [SPOUSE_NAME] end,
  [SUPERVISOR] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [SUPERVISOR] end,
  [VIP] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [VIP] end,
  [WEIGHT] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [WEIGHT] end,
  [BIRTH_CITY] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [BIRTH_CITY] end,
  [BIRTH_COUNTRY] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [BIRTH_COUNTRY] end,
  [DOMICILE_COUNTRY] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [DOMICILE_COUNTRY] end,
  [EDUCATION_CODE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [EDUCATION_CODE] end,
  [HEIGHT_UOM] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [HEIGHT_UOM] end,
  [MOTHER_TONGUE] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [MOTHER_TONGUE] end,
  [NATIONALITY] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [NATIONALITY] end,
  [QUALIFICATION] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [QUALIFICATION] end,
  [RACE_CODE] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [RACE_CODE] end,
  [RELIGION_CODE] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [RELIGION_CODE] end,
  [RESIDENCE_STATUS] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [RESIDENCE_STATUS] end,
  [RESIDENCE_TYPE] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [RESIDENCE_TYPE] end,
  [WEIGHT_UOM] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [WEIGHT_UOM] end,
  [OVERALL_RATE_CATG] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [OVERALL_RATE_CATG] end,
  [SIGNATURE] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [SIGNATURE] end,
  [PHOTOGRAPH] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [PHOTOGRAPH] end,
  [LAST_CONTACT_REMARKS] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [LAST_CONTACT_REMARKS] end,
  [CONTACT_CLIENT_ATTEMPTS] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [CONTACT_CLIENT_ATTEMPTS] end,
  [UNION_MEMBER] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [UNION_MEMBER] end,
  [DOB] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [DOB] end,
  [BEST_TIME_TO_CALL_FROM] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [BEST_TIME_TO_CALL_FROM] end,
  [BEST_TIME_TO_CALL_TO] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [BEST_TIME_TO_CALL_TO] end,
  [LAST_MEDICAL_DATE] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [LAST_MEDICAL_DATE] end,
  [VISA_EXPIRY_DATE] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [VISA_EXPIRY_DATE] end,
  [WEDDING_DATE] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [WEDDING_DATE] end,
  [CONTACTED_CLIENT_LAST_DATE] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [CONTACTED_CLIENT_LAST_DATE] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_IND_HIST]', @param2=@primarykey_text   End
end 
end 
