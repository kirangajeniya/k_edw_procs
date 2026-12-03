-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboPARTY_CORP_CUST_HIST

create procedure [sp_MSins_dboPARTY_CORP_CUST_HIST]
    @c1 varchar(12),
    @c2 numeric(4,0),
    @c3 varchar(40),
    @c4 varchar(12),
    @c5 numeric(8,2),
    @c6 numeric(8,2),
    @c7 varchar(40),
    @c8 varchar(12),
    @c9 varchar(12),
    @c10 varchar(40),
    @c11 varchar(16),
    @c12 varchar(1),
    @c13 datetime2(0)
as
begin  
 insert into [FGEN_SG].[PARTY_CORP_CUST_HIST] (
  [PARTYID],
  [SCN],
  [ANNUAL_REVENUES],
  [INTRODUCING_AGENT],
  [NUMBER_OF_BRANCHES],
  [NUMBER_OF_EMPLOYEES],
  [PROFIT_LAST_YEAR],
  [SERVICING_AGENT],
  [SERVICING_STAFF],
  [TAX_OFFICE],
  [TAX_BRACKET_CODE],
  [VIP],
  [INTRODUCTION_DATE]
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
