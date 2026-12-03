-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIAXMMCCD

create procedure [sp_MSins_dboIAXMMCCD]
    @c1 varchar(4),
    @c2 varchar(4),
    @c3 varchar(256),
    @c4 varchar(30),
    @c5 varchar(8),
    @c6 varchar(8),
    @c7 numeric(6,0),
    @c8 numeric(6,0),
    @c9 varchar(1),
    @c10 varchar(3),
    @c11 varchar(8),
    @c12 varchar(8),
    @c13 numeric(6,0),
    @c14 numeric(6,0),
    @c15 varchar(1),
    @c16 varchar(3),
    @c17 varchar(8),
    @c18 varchar(8),
    @c19 numeric(6,0),
    @c20 numeric(6,0),
    @c21 varchar(1),
    @c22 numeric(12,0),
    @c23 numeric(6,0),
    @c24 numeric(6,0),
    @c25 varchar(120),
    @c26 varchar(120),
    @c27 varchar(120),
    @c28 numeric(12,8),
    @c29 varchar(10),
    @c30 varchar(1),
    @c31 varchar(5),
    @c32 varchar(2000),
    @c33 varchar(2000),
    @c34 varchar(256),
    @c35 varchar(120),
    @c36 varchar(120)
as
begin  
 insert into [FGEN_SG].[IAXMMCCD] (
  [IAXMC_TP],
  [IAXMC_CD],
  [IAXMC_CD_DC],
  [IAXMC_ENT_ID],
  [IAXMC_ENT_TRM_ID],
  [IAXMC_ENT_FNC_ID],
  [IAXMC_ENT_DT],
  [IAXMC_ENT_TM],
  [IAXMC_ENT_MOD],
  [IAXMC_AUT_ID1],
  [IAXMC_AUT_TRM1],
  [IAXMC_AUT_FNC1],
  [IAXMC_AUT_DT1],
  [IAXMC_AUT_TM1],
  [IAXMC_AUT_MOD1],
  [IAXMC_AUT_ID2],
  [IAXMC_AUT_TRM2],
  [IAXMC_AUT_FNC2],
  [IAXMC_AUT_DT2],
  [IAXMC_AUT_TM2],
  [IAXMC_AUT_MOD2],
  [IAXMC_TRANS_ID],
  [IAXMC_EFF_DT],
  [IAXMC_EFF_TM],
  [IAXMC_SUB_CD3],
  [IAXMC_SUB_CD4],
  [IAXMC_SUB_CD5],
  [IAXMC_SUB_RATE],
  [ZS_SDAV],
  [DEFUNCT],
  [HASALLOW],
  [GRP_LIST],
  [PROD_LIST],
  [IAXMC_CD_DC2],
  [IAXMC_SUB_CD1],
  [IAXMC_SUB_CD2]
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
  @c24,
  @c25,
  @c26,
  @c27,
  @c28,
  @c29,
  @c30,
  @c31,
  @c32,
  @c33,
  @c34,
  @c35,
  @c36 ) 
end  
