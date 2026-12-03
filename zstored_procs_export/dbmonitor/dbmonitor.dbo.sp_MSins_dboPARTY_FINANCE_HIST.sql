-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboPARTY_FINANCE_HIST

create procedure [sp_MSins_dboPARTY_FINANCE_HIST]
    @c1 varchar(12),
    @c2 numeric(4,0),
    @c3 float,
    @c4 float,
    @c5 float,
    @c6 float,
    @c7 float,
    @c8 float,
    @c9 char(1),
    @c10 float,
    @c11 float,
    @c12 varchar(40),
    @c13 varchar(16),
    @c14 varchar(16),
    @c15 varchar(16),
    @c16 varchar(16)
as
begin  
 insert into [FGEN_SG].[PARTY_FINANCE_HIST] (
  [PARTYID],
  [SCN],
  [EST_GROSS_ANNUAL_OTHER_INCOME],
  [EST_NET_WORTH],
  [EST_TOTAL_LIABILITIES],
  [GROSS_ANNUAL_DISPOSABLE_INCOME],
  [GROSS_ANNUAL_INCOME],
  [GROSS_MON_SAL],
  [INCOME_INFO_FROM_PARTY],
  [NET_INCOME_AMT],
  [NET_SAVINGS_AMT],
  [TAX_OFFICE],
  [ANNUAL_INCOME_GROUP_CODE],
  [CURRENCY_FOR_INCOME],
  [NET_WORTH_GROUP_CODE],
  [TAX_BRACKET_CODE]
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
  @c16 ) 
end  
