-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIDM_H_USER

create procedure [sp_MSins_dboIDM_H_USER]
    @c1 varchar(40),
    @c2 numeric(5,0),
    @c3 datetime2(6),
    @c4 varchar(40),
    @c5 varchar(40),
    @c6 varchar(40),
    @c7 varchar(40),
    @c8 varchar(100),
    @c9 varchar(40),
    @c10 varchar(40),
    @c11 varchar(1),
    @c12 varchar(40),
    @c13 varchar(40),
    @c14 varchar(2),
    @c15 varchar(20),
    @c16 varchar(80),
    @c17 varchar(20),
    @c18 numeric(2,0),
    @c19 numeric(2,0),
    @c20 datetime2(0),
    @c21 varchar(max),
    @c22 varchar(max),
    @c23 varchar(2000),
    @c24 varchar(5),
    @c25 varchar(2000),
    @c26 varchar(500),
    @c27 varchar(500),
    @c28 varchar(500),
    @c29 varchar(500),
    @c30 varchar(50),
    @c31 float,
    @c32 varchar(40),
    @c33 varchar(40),
    @c34 varchar(40),
    @c35 datetime2(0),
    @c36 varchar(20),
    @c37 varchar(40),
    @c38 varchar(100),
    @c39 varchar(100)
as
begin  
 insert into [FGEN_SG].[IDM_H_USER] (
  [USER_ID],
  [MOD_COUNT],
  [MOD_DATE_TIME],
  [USER_ADS_ID],
  [USER_PORTAL_ID],
  [USER_PARTY_ID],
  [USER_PARENT],
  [USER_NAME],
  [USER_CREATOR_ID],
  [USER_TYPE],
  [USER_STATUS],
  [USER_AUTHGROUP],
  [USER_GROUP],
  [USER_BRANCH],
  [USER_LANG],
  [USER_EMAIL],
  [USER_MOBILE],
  [USER_RETRY_COUNT],
  [USER_MAX_RETRY_COUNT],
  [USER_EXPIRY_DATE],
  [USER_PREFERENCES],
  [USER_REMARKS],
  [GRP_LIST],
  [HASALLOW],
  [PROD_LIST],
  [RECOVERYQUESTION1],
  [RECOVERYQUESTION2],
  [RECOVERYANSWER1],
  [RECOVERYANSWER2],
  [USER_NODE],
  [USER_AUTHORIZATION_LEVEL],
  [USER_AGENCY_CODE],
  [USER_SUBAGENCY_CODE],
  [USER_TECHNICAL],
  [USER_VALID_FROM],
  [USER_PHONE],
  [USER_OTHER_PARTY],
  [PRINTER_ID],
  [USER_THEME]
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
  @c39 ) 
end  
