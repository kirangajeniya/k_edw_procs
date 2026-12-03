-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboPARTY_PHONE_HIST

create procedure [sp_MSins_dboPARTY_PHONE_HIST]
    @c1 varchar(12),
    @c2 numeric(4,0),
    @c3 varchar(2),
    @c4 varchar(16),
    @c5 varchar(16),
    @c6 varchar(20),
    @c7 varchar(16),
    @c8 varchar(255),
    @c9 varchar(30),
    @c10 varchar(30),
    @c11 varchar(255),
    @c12 varchar(30)
as
begin  
 insert into [FGEN_SG].[PARTY_PHONE_HIST] (
  [PARTYID],
  [SCN],
  [PURPOSE],
  [COUNTRY_CODE],
  [AREA_CODE],
  [PHONE_CODE],
  [EXTN_CODE],
  [SP_EMAIL],
  [SP_NAME],
  [SP_PHONE],
  [SP_WEB_ID],
  [OLD_PHONE]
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
  @c12 ) 
end  
