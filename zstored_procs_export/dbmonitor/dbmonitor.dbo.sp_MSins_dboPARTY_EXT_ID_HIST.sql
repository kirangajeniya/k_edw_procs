-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboPARTY_EXT_ID_HIST

create procedure [sp_MSins_dboPARTY_EXT_ID_HIST]
    @c1 varchar(12),
    @c2 numeric(4,0),
    @c3 varchar(2),
    @c4 varchar(255),
    @c5 varchar(16)
as
begin  
 insert into [FGEN_SG].[PARTY_EXT_ID_HIST] (
  [PARTYID],
  [SCN],
  [PURPOSE],
  [ID],
  [COUNTRY]
 ) values (
  @c1,
  @c2,
  @c3,
  @c4,
  @c5 ) 
end  
