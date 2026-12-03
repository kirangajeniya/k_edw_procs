-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboPARTY_TEXT_ADDR_HIST

create procedure [sp_MSins_dboPARTY_TEXT_ADDR_HIST]
    @c1 varchar(12),
    @c2 numeric(4,0),
    @c3 varchar(2),
    @c4 char(1),
    @c5 varchar(255),
    @c6 varchar(255),
    @c7 varchar(255),
    @c8 varchar(255),
    @c9 varchar(100),
    @c10 varchar(4),
    @c11 varchar(4),
    @c12 varchar(25),
    @c13 varchar(40),
    @c14 varchar(40),
    @c15 varchar(25),
    @c16 varchar(25),
    @c17 varchar(40),
    @c18 varchar(255),
    @c19 varchar(25),
    @c20 varchar(255),
    @c21 varchar(10),
    @c22 varchar(50),
    @c23 datetime2(0),
    @c24 datetime2(0)
as
begin  
 insert into [FGEN_SG].[PARTY_TEXT_ADDR_HIST] (
  [PARTYID],
  [SCN],
  [PURPOSE],
  [ACTIVE],
  [LINE1],
  [LINE3],
  [LINE2],
  [LINE4],
  [EMAIL],
  [APT_NO],
  [FLOOR],
  [BLOCK],
  [ST_NAME],
  [ST_NUMBER],
  [CITY],
  [COUNTRY],
  [DISTRICT],
  [DOC_LOC],
  [GEO_CODE],
  [MATCH_CODE],
  [STATE],
  [ZIP],
  [AV_FROM],
  [AV_TO]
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
  @c24 ) 
end  
