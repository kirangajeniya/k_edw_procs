-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboPARTY_IND_CUST_HIST

create procedure [sp_MSins_dboPARTY_IND_CUST_HIST]
    @c1 varchar(12),
    @c2 numeric(4,0),
    @c3 char(1),
    @c4 varchar(25),
    @c5 varchar(90),
    @c6 varchar(16),
    @c7 varchar(16),
    @c8 varchar(25),
    @c9 varchar(25),
    @c10 varchar(12),
    @c11 varchar(12),
    @c12 char(1),
    @c13 char(1),
    @c14 char(1),
    @c15 varchar(255),
    @c16 float,
    @c17 float,
    @c18 char(1),
    @c19 char(1),
    @c20 varchar(255),
    @c21 varchar(12),
    @c22 varchar(12),
    @c23 varchar(25),
    @c24 varchar(16),
    @c25 varchar(16),
    @c26 varchar(16),
    @c27 varchar(16),
    @c28 varchar(16),
    @c29 varchar(16),
    @c30 varchar(16),
    @c31 varchar(16),
    @c32 varchar(16),
    @c33 varchar(16),
    @c34 varchar(16),
    @c35 varchar(16),
    @c36 varchar(16),
    @c37 varchar(16),
    @c38 varchar(16),
    @c39 varchar(16),
    @c40 varchar(16),
    @c41 varchar(16),
    @c42 varchar(16),
    @c43 varchar(16),
    @c44 varchar(16),
    @c45 varchar(16),
    @c46 varchar(16),
    @c47 varchar(16),
    @c48 varchar(16),
    @c49 varchar(16),
    @c50 datetime2(0),
    @c51 datetime2(0),
    @c52 datetime2(0),
    @c53 datetime2(0),
    @c54 datetime2(0),
    @c55 datetime2(0)
as
begin  
 insert into [FGEN_SG].[PARTY_IND_CUST_HIST] (
  [PARTYID],
  [SCN],
  [AGE_ADMITTED],
  [DEPARTMENT_ID],
  [DEPARTMENT_NAME],
  [DRIVING_LICENSE_COUNTRY],
  [DRIVING_LICENSE_STATE],
  [HEIGHT],
  [HIGHEST_EDUCATION],
  [HOUSEHOLD_ID],
  [INTRODUCING_AGENT],
  [IS_SALES_STAFF],
  [IS_VIP],
  [LIA],
  [LIA_REASON],
  [NO_OF_CHILDREN],
  [NO_OF_DEPENDENTS],
  [NTU],
  [RESTRICTION_INDICATOR],
  [RESTRICTION_REASON],
  [SERVICING_STAFF],
  [SERVISING_AGENT],
  [WEIGHT],
  [ADDRESS_FOR_CORRESPONDENCE],
  [BIRTH_CITY],
  [BIRTH_COUNTRY],
  [BIRTH_STATE],
  [EDUCATION],
  [EMAIL_FOR_NOTIFICATION],
  [INSURANCE_NEEDS1],
  [INSURANCE_NEEDS2],
  [INSURANCE_NEEDS3],
  [LANGUAGE1],
  [LANGUAGE2],
  [LANGUAGE3],
  [MOTHERTONGUE],
  [OVERALL_RATING],
  [PHONE_FOR_COMMUNICATION],
  [RACE],
  [RELIGION],
  [RESIDENCE_STATUS],
  [RESIDENCE_TYPE],
  [SOURCE_OF_LEAD],
  [TYPE_OF_WEEKLY_OFF_DAY1],
  [TYPE_OF_WEELY_OFF_DAY2],
  [UOM_HEIGHT],
  [UOM_WEIGHT],
  [WEEKLY_OFF_DAY1],
  [WEEKLY_OFF_DAY2],
  [EST_MORTALITY_DATE],
  [EST_RETIREMENT_DATE],
  [INTRODUCTION_DATE],
  [TERMINATION_DATE],
  [WEDDING_DATE],
  [LAST_RATED_DT]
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
  @c55 ) 
end  
