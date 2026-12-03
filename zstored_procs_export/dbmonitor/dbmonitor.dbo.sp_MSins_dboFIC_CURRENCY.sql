-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboFIC_CURRENCY

create procedure [sp_MSins_dboFIC_CURRENCY]
    @c1 varchar(4),
    @c2 varchar(4),
    @c3 varchar(30),
    @c4 varchar(1),
    @c5 numeric(2,0),
    @c6 numeric(1,0),
    @c7 numeric(20,0),
    @c8 varchar(30),
    @c9 varchar(30),
    @c10 varchar(30),
    @c11 varchar(30),
    @c12 numeric(6,0),
    @c13 numeric(6,0),
    @c14 varchar(5),
    @c15 varchar(2000),
    @c16 varchar(2000),
    @c17 varchar(10)
as
begin  
 insert into [FGEN_SG].[FIC_CURRENCY] (
  [CR_CD],
  [CR_CD_ISO],
  [CR_CD_DC],
  [CR_CD_TP],
  [CR_PRECISION],
  [CR_ROUND_RULE],
  [CR_SCALE],
  [CR_UNIT_MAJOR],
  [CR_UNIT_MINOR],
  [CR_DIS_FORMAT],
  [CR_ENT_ID],
  [CR_ENT_DT],
  [CR_ENT_TM],
  [HASALLOW],
  [GRP_LIST],
  [PROD_LIST],
  [CR_WORD_DISP_FORMAT]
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
