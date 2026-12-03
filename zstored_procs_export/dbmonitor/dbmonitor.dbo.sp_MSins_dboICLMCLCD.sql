-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboICLMCLCD

create procedure [sp_MSins_dboICLMCLCD]
    @c1 varchar(6),
    @c2 varchar(120),
    @c3 varchar(1),
    @c4 varchar(3),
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
    @c25 numeric(1,0),
    @c26 varchar(1),
    @c27 varchar(2),
    @c28 varchar(10),
    @c29 varchar(1),
    @c30 varchar(5),
    @c31 varchar(2000),
    @c32 varchar(2000)
as
begin  
 insert into [FGEN_SG].[ICLMCLCD] (
  [ICLCC_CLM_CD],
  [ICLCC_CLM_CD_DC],
  [ICLCC_CLM_CD_TP],
  [ICLCC_ENT_ID],
  [ICLCC_ENT_TRM_ID],
  [ICLCC_ENT_FNC_ID],
  [ICLCC_ENT_DT],
  [ICLCC_ENT_TM],
  [ICLCC_ENT_MOD],
  [ICLCC_AUT_ID1],
  [ICLCC_AUT_TRM1],
  [ICLCC_AUT_FNC1],
  [ICLCC_AUT_DT1],
  [ICLCC_AUT_TM1],
  [ICLCC_AUT_MOD1],
  [ICLCC_AUT_ID2],
  [ICLCC_AUT_TRM2],
  [ICLCC_AUT_FNC2],
  [ICLCC_AUT_DT2],
  [ICLCC_AUT_TM2],
  [ICLCC_AUT_MOD2],
  [ICLCC_TRANS_ID],
  [ICLCC_EFF_DT],
  [ICLCC_EFF_TM],
  [ICLCC_GNRPT_BSK_NO],
  [ICLCC_GST_FLG],
  [ICLCC_CSPL_TAG],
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
  @c32 ) 
end  
