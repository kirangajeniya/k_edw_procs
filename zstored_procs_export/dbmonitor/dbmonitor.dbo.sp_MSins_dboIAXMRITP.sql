-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIAXMRITP

create procedure [sp_MSins_dboIAXMRITP]
    @c1 varchar(2),
    @c2 varchar(30),
    @c3 varchar(1),
    @c4 varchar(1),
    @c5 varchar(1),
    @c6 varchar(30),
    @c7 varchar(8),
    @c8 varchar(8),
    @c9 numeric(6,0),
    @c10 numeric(6,0),
    @c11 varchar(1),
    @c12 varchar(3),
    @c13 varchar(8),
    @c14 varchar(8),
    @c15 numeric(6,0),
    @c16 numeric(6,0),
    @c17 varchar(1),
    @c18 varchar(3),
    @c19 varchar(8),
    @c20 varchar(8),
    @c21 numeric(6,0),
    @c22 numeric(6,0),
    @c23 varchar(1),
    @c24 numeric(12,0),
    @c25 numeric(6,0),
    @c26 numeric(6,0),
    @c27 varchar(1),
    @c28 varchar(1),
    @c29 varchar(1),
    @c30 numeric(1,0),
    @c31 varchar(10),
    @c32 varchar(5),
    @c33 varchar(1),
    @c34 varchar(2000),
    @c35 varchar(2000)
as
begin  
 insert into [FGEN_SG].[IAXMRITP] (
  [IAXRT_CD],
  [IAXRT_DC],
  [IAXRT_TTY_FAC],
  [IAXRT_BORD_PRT_IND],
  [IAXRT_CAT],
  [IAXRT_ENT_ID],
  [IAXRT_ENT_TRM_ID],
  [IAXRT_ENT_FNC_ID],
  [IAXRT_ENT_DT],
  [IAXRT_ENT_TM],
  [IAXRT_ENT_MOD],
  [IAXRT_AUT_ID1],
  [IAXRT_AUT_TRM1],
  [IAXRT_AUT_FNC1],
  [IAXRT_AUT_DT1],
  [IAXRT_AUT_TM1],
  [IAXRT_AUT_MOD1],
  [IAXRT_AUT_ID2],
  [IAXRT_AUT_TRM2],
  [IAXRT_AUT_FNC2],
  [IAXRT_AUT_DT2],
  [IAXRT_AUT_TM2],
  [IAXRT_AUT_MOD2],
  [IAXRT_TRANS_ID],
  [IAXRT_EFF_DT],
  [IAXRT_EFF_TM],
  [IAXRT_SUB_CD3],
  [IAXRT_SUB_CD4],
  [IAXRT_SUB_CD5],
  [IAXRT_GNRPT_BSK_NO],
  [ZS_SDAV],
  [HASALLOW],
  [DEFUNCT],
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
  @c35 ) 
end  
