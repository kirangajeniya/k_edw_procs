-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboPARTY_NAME_HIST

create procedure [sp_MSins_dboPARTY_NAME_HIST]
    @c1 varchar(12),
    @c2 numeric(4,0),
    @c3 varchar(25),
    @c4 varchar(25),
    @c5 char(1),
    @c6 varchar(30),
    @c7 varchar(30),
    @c8 varchar(30),
    @c9 varchar(30),
    @c10 varchar(30),
    @c11 varchar(90),
    @c12 varchar(120),
    @c13 char(1)
as
begin  
 insert into [FGEN_SG].[PARTY_NAME_HIST] (
  [PARTYID],
  [SCN],
  [PREFIX],
  [SUFFIX],
  [SURNAME_FIRST],
  [ALIAS],
  [FIRST_NAME],
  [LAST_NAME],
  [MIDDLE_NAME],
  [NICK_NAME],
  [FULL_NAME],
  [NAME2],
  [PRINT_PREFIX_SUFFIX]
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
  @c13 ) 
end  
