-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboFIC_CURRENCY_EXCHRT

create procedure [sp_MSins_dboFIC_CURRENCY_EXCHRT]
    @c1 varchar(4),
    @c2 numeric(6,0),
    @c3 numeric(6,0),
    @c4 numeric(12,6),
    @c5 numeric(12,6),
    @c6 varchar(30),
    @c7 numeric(6,0),
    @c8 numeric(6,0),
    @c9 char(36),
    @c10 uniqueidentifier
as
begin  
 insert into [FGEN_SG].[FIC_CURRENCY_EXCHRT] (
  [CREX_CURR_CD],
  [CREX_FROM_DT],
  [CREX_TO_DT],
  [CREX_BUY_RATE],
  [CREX_SELL_RATE],
  [CREX_ENT_ID],
  [CREX_ENT_DT],
  [CREX_ENT_TM],
  [ROWID_],
  [ROWID]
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
  @c10 ) 
end  
