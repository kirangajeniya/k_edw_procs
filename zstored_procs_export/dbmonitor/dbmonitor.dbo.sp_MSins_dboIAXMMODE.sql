-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIAXMMODE

create procedure [sp_MSins_dboIAXMMODE]
    @c1 varchar(4),
    @c2 varchar(30),
    @c3 numeric(2,0),
    @c4 numeric(2,0),
    @c5 numeric(2,0),
    @c6 numeric(2,0),
    @c7 varchar(10),
    @c8 varchar(1),
    @c9 varchar(5),
    @c10 varchar(2000),
    @c11 varchar(2000)
as
begin  
 insert into [FGEN_SG].[IAXMMODE] (
  [IACOD_MODE],
  [IADES_MODE],
  [INNUM_PART],
  [INNUM_INSTL],
  [INNUM_2ND_INSTL_OFFSET],
  [INNUM_SUB_INSTL_OFFSET],
  [ZS_SDAV],
  [DEFUNCT],
  [HASALLOW],
  [GRP_LIST],
  [PROD_LIST]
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
  @c11 ) 
end  
