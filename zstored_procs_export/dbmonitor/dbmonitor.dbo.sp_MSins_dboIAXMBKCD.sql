-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIAXMBKCD

create procedure [sp_MSins_dboIAXMBKCD]
    @c1 varchar(3),
    @c2 varchar(4),
    @c3 varchar(12),
    @c4 varchar(20),
    @c5 varchar(8),
    @c6 varchar(4),
    @c7 varchar(40),
    @c8 varchar(30),
    @c9 varchar(8),
    @c10 varchar(8),
    @c11 numeric(6,0),
    @c12 numeric(6,0),
    @c13 varchar(1),
    @c14 varchar(3),
    @c15 varchar(8),
    @c16 varchar(8),
    @c17 numeric(6,0),
    @c18 numeric(6,0),
    @c19 varchar(1),
    @c20 varchar(3),
    @c21 varchar(8),
    @c22 varchar(8),
    @c23 numeric(6,0),
    @c24 numeric(6,0),
    @c25 varchar(1),
    @c26 numeric(12,0),
    @c27 numeric(6,0),
    @c28 numeric(6,0),
    @c29 varchar(10),
    @c30 varchar(2000),
    @c31 varchar(1),
    @c32 varchar(5),
    @c33 varchar(2000),
    @c34 varchar(4),
    @c35 varchar(20)
as
begin  
 insert into [FGEN_SG].[IAXMBKCD] (
  [IAXBK_ID],
  [IAXBK_ACC_CUR],
  [IAXBK_ACC_CD],
  [IAXBK_ACC_NO],
  [IAXBK_GL_ACC_NO_MN],
  [IAXBK_GL_ACC_NO_SUB],
  [IAXBK_DC],
  [IAXBK_ENT_ID],
  [IAXBK_ENT_TRM_ID],
  [IAXBK_ENT_FNC_ID],
  [IAXBK_ENT_DT],
  [IAXBK_ENT_TM],
  [IAXBK_ENT_MOD],
  [IAXBK_AUT_ID1],
  [IAXBK_AUT_TRM1],
  [IAXBK_AUT_FNC1],
  [IAXBK_AUT_DT1],
  [IAXBK_AUT_TM1],
  [IAXBK_AUT_MOD1],
  [IAXBK_AUT_ID2],
  [IAXBK_AUT_TRM2],
  [IAXBK_AUT_FNC2],
  [IAXBK_AUT_DT2],
  [IAXBK_AUT_TM2],
  [IAXBK_AUT_MOD2],
  [IAXBK_TRANS_ID],
  [IAXBK_EFF_DT],
  [IAXBK_EFF_TM],
  [ZS_SDAV],
  [GRP_LIST],
  [DEFUNCT],
  [HASALLOW],
  [PROD_LIST],
  [IAXBK_DOM],
  [IAXMBK_SWIFT_IFSC_CODE]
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
