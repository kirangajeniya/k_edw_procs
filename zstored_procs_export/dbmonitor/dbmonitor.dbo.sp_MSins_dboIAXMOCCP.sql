-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIAXMOCCP

create procedure [sp_MSins_dboIAXMOCCP]
    @c1 varchar(8),
    @c2 varchar(256),
    @c3 varchar(20),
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
    @c25 varchar(10),
    @c26 varchar(1),
    @c27 varchar(5),
    @c28 varchar(2000),
    @c29 varchar(2000),
    @c30 varchar(256)
as
begin  
 insert into [FGEN_SG].[IAXMOCCP] (
  [IAXOC_CD],
  [IAXOC_CD_DC],
  [IAXOC_CD_WARRANTY],
  [IAXOC_ENT_ID],
  [IAXOC_ENT_TRM_ID],
  [IAXOC_ENT_FNC_ID],
  [IAXOC_ENT_DT],
  [IAXOC_ENT_TM],
  [IAXOC_ENT_MOD],
  [IAXOC_AUT_ID1],
  [IAXOC_AUT_TRM1],
  [IAXOC_AUT_FNC1],
  [IAXOC_AUT_DT1],
  [IAXOC_AUT_TM1],
  [IAXOC_AUT_MOD1],
  [IAXOC_AUT_ID2],
  [IAXOC_AUT_TRM2],
  [IAXOC_AUT_FNC2],
  [IAXOC_AUT_DT2],
  [IAXOC_AUT_TM2],
  [IAXOC_AUT_MOD2],
  [IAXOC_TRANS_ID],
  [IAXOC_EFF_DT],
  [IAXOC_EFF_TM],
  [ZS_SDAV],
  [DEFUNCT],
  [HASALLOW],
  [GRP_LIST],
  [PROD_LIST],
  [IAXOC_CD_DC2]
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
  @c30 ) 
end  
