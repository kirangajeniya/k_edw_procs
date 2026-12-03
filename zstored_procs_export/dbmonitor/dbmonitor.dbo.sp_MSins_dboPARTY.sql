-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboPARTY

create procedure [sp_MSins_dboPARTY]
    @c1 varchar(12),
    @c2 varchar(1),
    @c3 varchar(30),
    @c4 varchar(30),
    @c5 varchar(30),
    @c6 varchar(30),
    @c7 varchar(25),
    @c8 varchar(25),
    @c9 varchar(25),
    @c10 varchar(16),
    @c11 varchar(12),
    @c12 varchar(40),
    @c13 varchar(90),
    @c14 varchar(25),
    @c15 varchar(25),
    @c16 varchar(25),
    @c17 char(1),
    @c18 char(1),
    @c19 varchar(25),
    @c20 char(1),
    @c21 char(1),
    @c22 varchar(12),
    @c23 varchar(255),
    @c24 varchar(25),
    @c25 char(1),
    @c26 float,
    @c27 float,
    @c28 varchar(25),
    @c29 varchar(25),
    @c30 varchar(25),
    @c31 varchar(255),
    @c32 float,
    @c33 float,
    @c34 float,
    @c35 float,
    @c36 varchar(25),
    @c37 varchar(25),
    @c38 varchar(25),
    @c39 varchar(90),
    @c40 varchar(25),
    @c41 varchar(25),
    @c42 varchar(25),
    @c43 float,
    @c44 float,
    @c45 float,
    @c46 float,
    @c47 varchar(16),
    @c48 varchar(25),
    @c49 varchar(25),
    @c50 varchar(40),
    @c51 varchar(12),
    @c52 varchar(25),
    @c53 varchar(25),
    @c54 varchar(12),
    @c55 varchar(30),
    @c56 numeric(4,0),
    @c57 char(1),
    @c58 varchar(25),
    @c59 varchar(25),
    @c60 varchar(25),
    @c61 varchar(25),
    @c62 char(1),
    @c63 varchar(25),
    @c64 varchar(25),
    @c65 varchar(12),
    @c66 varchar(255),
    @c67 varchar(255),
    @c68 varchar(255),
    @c69 varchar(255),
    @c70 varchar(255),
    @c71 datetime2(0),
    @c72 datetime2(0),
    @c73 datetime2(0),
    @c74 datetime2(0)
as
begin  
 insert into [FGEN_SG].[PARTY] (
  [PARTYID],
  [TYPE],
  [LAST_NAME],
  [FIRST_NAME],
  [MIDDLE_NAME],
  [NICK_NAME],
  [PREFIX],
  [SUFFIX],
  [DOMICILE_COUNTRY],
  [REASON_FOR_TERM],
  [BANK_CODE],
  [AC_NUMBER],
  [FULL_NAME],
  [NATIONALITY],
  [LICENSED_COUNTRY],
  [SOURCE_OF_LEAD],
  [SEX],
  [MARITAL_STATUS],
  [OVERALL_RATING],
  [LIA],
  [NTU],
  [INTRODUCING_AGENT],
  [REFERRAL_INFO],
  [CAMPAIGN],
  [SMOKER],
  [HEIGHT],
  [WEIGHT],
  [RELIGION],
  [EDUCATION_CODE],
  [HIGHEST_EDUCATION],
  [EXT_ID],
  [NUMBER_OF_DEPENDENTS],
  [NUMBER_OF_DEP_SP],
  [NUMBER_OF_CHILDREN],
  [NUMBER_OF_DEP_OTH],
  [RESIDENCE_TYPE],
  [RESIDENCE_STATUS],
  [EMPLOYER],
  [DEPARTMENT_NAME],
  [PAYROLL_ID],
  [ANNUAL_INCOME_GROUP_CODE],
  [NET_WORTH_GROUP_CODE],
  [GROSS_MON_SAL],
  [GROSS_ANNUAL_INCOME],
  [GROSS_ANNUAL_DISPOSABLE_INCOME],
  [NET_WORTH],
  [METHOD_OF_PAYMENT],
  [CURRENCY_FOR_INCOME],
  [TAX_BRACKET_CODE],
  [DRW_BANK_BRANCH],
  [SERVISING_AGENT],
  [ORGANIZATION_INDUSTRY_CODE],
  [INDUSTRY_CODE],
  [IMMEDIATE_SUP],
  [UPDATED_BY],
  [LAST_MVMT_NO],
  [VIP_FLAG],
  [DISTRIBUTION_OUTLET_TYPE],
  [COMMISSION_CATEGORY],
  [OVERRIDER_CATEGORY],
  [STATEMENT_OF_ACCOUNT_FREQUENCY],
  [BAD_NAMES],
  [PASSPORT],
  [REGISTRATION_NUMBER],
  [HOUSE_HOLD],
  [CONTACT_NAME],
  [NATURALID],
  [PHONE],
  [ROLE],
  [REASON_UPDATE],
  [REG_OR_DOB_DT],
  [TERMINATION_DATE],
  [INTRODUCTION_DATE],
  [DATE_LAST_UPDATED]
 ) values (
  @c1,
  @c2,
  @c3,
  @c4,
  @c5,
  @c6,
  @c7,
  @c8,
  @c9,
  @c10,
  @c11,
  @c12,
  @c13,
  @c14,
  @c15,
  @c16,
  @c17,
  @c18,
  @c19,
  @c20,
  @c21,
  @c22,
  @c23,
  @c24,
  @c25,
  @c26,
  @c27,
  @c28,
  @c29,
  @c30,
  @c31,
  @c32,
  @c33,
  @c34,
  @c35,
  @c36,
  @c37,
  @c38,
  @c39,
  @c40,
  @c41,
  @c42,
  @c43,
  @c44,
  @c45,
  @c46,
  @c47,
  @c48,
  @c49,
  @c50,
  @c51,
  @c52,
  @c53,
  @c54,
  @c55,
  @c56,
  @c57,
  @c58,
  @c59,
  @c60,
  @c61,
  @c62,
  @c63,
  @c64,
  @c65,
  @c66,
  @c67,
  @c68,
  @c69,
  @c70,
  @c71,
  @c72,
  @c73,
  @c74 ) 
end  
