-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboPARTY_IND_HIST

create procedure [sp_MSins_dboPARTY_IND_HIST]
    @c1 varchar(12),
    @c2 numeric(4,0),
    @c3 varchar(16),
    @c4 char(1),
    @c5 varchar(25),
    @c6 varchar(25),
    @c7 varchar(16),
    @c8 varchar(16),
    @c9 char(1),
    @c10 float,
    @c11 char(1),
    @c12 float,
    @c13 float,
    @c14 float,
    @c15 float,
    @c16 varchar(10),
    @c17 char(1),
    @c18 char(1),
    @c19 varchar(12),
    @c20 varchar(90),
    @c21 varchar(12),
    @c22 char(1),
    @c23 float,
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
    @c38 varbinary(max),
    @c39 varbinary(max),
    @c40 varchar(255),
    @c41 numeric(3,0),
    @c42 char(1),
    @c43 datetime2(0),
    @c44 datetime2(0),
    @c45 datetime2(0),
    @c46 datetime2(0),
    @c47 datetime2(0),
    @c48 datetime2(0),
    @c49 datetime2(0)
as
begin  
 insert into [FGEN_SG].[PARTY_IND_HIST] (
  [PARTYID],
  [SCN],
  [SEX],
  [AGE_ADMITTED],
  [BIRTH_JURISDICTION],
  [CAR_NUMBER],
  [DRIVERS_LICENSE_COUNTRY],
  [DRIVERS_LICENSE_STATE],
  [HEAD_IND],
  [HEIGHT],
  [MARITAL_STATUS],
  [NUMBER_OF_CHILDREN],
  [NUMBER_OF_DEPENDENTS],
  [NUMBER_OF_DEP_OTH],
  [NUMBER_OF_DEP_SP],
  [PREFERRED_COMMUNICATION],
  [SALES_STAFF],
  [SMOKER],
  [SPOUSE],
  [SPOUSE_NAME],
  [SUPERVISOR],
  [VIP],
  [WEIGHT],
  [BIRTH_CITY],
  [BIRTH_COUNTRY],
  [DOMICILE_COUNTRY],
  [EDUCATION_CODE],
  [HEIGHT_UOM],
  [MOTHER_TONGUE],
  [NATIONALITY],
  [QUALIFICATION],
  [RACE_CODE],
  [RELIGION_CODE],
  [RESIDENCE_STATUS],
  [RESIDENCE_TYPE],
  [WEIGHT_UOM],
  [OVERALL_RATE_CATG],
  [SIGNATURE],
  [PHOTOGRAPH],
  [LAST_CONTACT_REMARKS],
  [CONTACT_CLIENT_ATTEMPTS],
  [UNION_MEMBER],
  [DOB],
  [BEST_TIME_TO_CALL_FROM],
  [BEST_TIME_TO_CALL_TO],
  [LAST_MEDICAL_DATE],
  [VISA_EXPIRY_DATE],
  [WEDDING_DATE],
  [CONTACTED_CLIENT_LAST_DATE]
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
  @c49 ) 
end  
