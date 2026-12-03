-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboPARTY_TEXT_CONT_HIST

create procedure [sp_MSins_dboPARTY_TEXT_CONT_HIST]
    @c1 varchar(12),
    @c2 numeric(4,0),
    @c3 varchar(2),
    @c4 varchar(90),
    @c5 varchar(255),
    @c6 varchar(12),
    @c7 varchar(255),
    @c8 varchar(25),
    @c9 varchar(40),
    @c10 varchar(10),
    @c11 varchar(10),
    @c12 varchar(10),
    @c13 varchar(40),
    @c14 varchar(30)
as
begin  
 insert into [FGEN_SG].[PARTY_TEXT_CONT_HIST] (
  [PARTYID],
  [SCN],
  [PURPOSE],
  [NAME],
  [ADDRESS],
  [PARTY_REF],
  [EMAIL_ID],
  [PHONE],
  [DESIGNATION],
  [P_ADDRESS_PURPOSE],
  [P_EMAILID_PURPOSE],
  [P_PHONE_PURPOSE],
  [DEPARTMENT],
  [REMARKS]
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
  @c14 ) 
end  
