-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIAXMCLAH

create procedure [sp_MSins_dboIAXMCLAH]
    @c1 varchar(6),
    @c2 varchar(255),
    @c3 numeric(3,0),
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
    @c26 varchar(2000),
    @c27 varchar(2000),
    @c28 varchar(1),
    @c29 varchar(5),
    @c30 varchar(max)
as
begin  
 insert into [FGEN_SG].[IAXMCLAH] (
  [IAXCH_CD],
  [IAXCH_DC],
  [IAXCH_LNS],
  [IAXCH_ENT_ID],
  [IAXCH_ENT_TRM_ID],
  [IAXCH_ENT_FNC_ID],
  [IAXCH_ENT_DT],
  [IAXCH_ENT_TM],
  [IAXCH_ENT_MOD],
  [IAXCH_AUT_ID1],
  [IAXCH_AUT_TRM1],
  [IAXCH_AUT_FNC1],
  [IAXCH_AUT_DT1],
  [IAXCH_AUT_TM1],
  [IAXCH_AUT_MOD1],
  [IAXCH_AUT_ID2],
  [IAXCH_AUT_TRM2],
  [IAXCH_AUT_FNC2],
  [IAXCH_AUT_DT2],
  [IAXCH_AUT_TM2],
  [IAXCH_AUT_MOD2],
  [IAXCH_TRANS_ID],
  [IAXCH_EFF_DT],
  [IAXCH_EFF_TM],
  [ZS_SDAV],
  [GRP_LIST],
  [PROD_LIST],
  [DEFUNCT],
  [HASALLOW],
  [IAXCH_TXT]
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
