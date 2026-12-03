-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboPARTY_CORP_HIST

create procedure [sp_MSins_dboPARTY_CORP_HIST]
    @c1 varchar(12),
    @c2 numeric(4,0),
    @c3 varchar(12),
    @c4 varchar(10),
    @c5 varbinary(max),
    @c6 numeric(21,6),
    @c7 float,
    @c8 varchar(16),
    @c9 varchar(16),
    @c10 varchar(12),
    @c11 varchar(255),
    @c12 varchar(12),
    @c13 varchar(100),
    @c14 numeric(4,0),
    @c15 varchar(10),
    @c16 varchar(10),
    @c17 datetime2(0)
as
begin  
 insert into [FGEN_SG].[PARTY_CORP_HIST] (
  [PARTYID],
  [SCN],
  [BRANCH],
  [CURRENCY],
  [LOGO],
  [NET_WORTH],
  [NUMBER_OF_EMPLOYES],
  [ORG_CODE],
  [ORG_CODE_FUNCTION],
  [PARENT_OFFICE],
  [REGISTRATION_NUMBER],
  [SUBBRANCH],
  [WEB_SITE],
  [YEAR_OF_INCORPORATION],
  [NATURE_OF_BUSINESS],
  [ORGANIZATION_INDUSTRY_CODE],
  [REGISTRATION_DATE]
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
  @c17 ) 
end  
