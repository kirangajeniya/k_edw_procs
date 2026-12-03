-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIAXMBRCH

create procedure [sp_MSins_dboIAXMBRCH]
    @c1 varchar(2),
    @c2 varchar(40),
    @c3 varchar(30),
    @c4 varchar(30),
    @c5 varchar(30),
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
    @c28 varchar(8),
    @c29 varchar(1),
    @c30 varchar(1),
    @c31 varchar(10),
    @c32 varchar(1),
    @c33 varchar(5),
    @c34 varchar(2000),
    @c35 varchar(2000)
as
begin  
 insert into [FGEN_SG].[IAXMBRCH] (
  [IAXBR_CD],
  [IAXBR_NM],
  [IAXBR_ADDR_1],
  [IAXBR_ADDR_2],
  [IAXBR_ADDR_3],
  [IAXBR_ENT_ID],
  [IAXBR_ENT_TRM_ID],
  [IAXBR_ENT_FNC_ID],
  [IAXBR_ENT_DT],
  [IAXBR_ENT_TM],
  [IAXBR_ENT_MOD],
  [IAXBR_AUT_ID1],
  [IAXBR_AUT_TRM1],
  [IAXBR_AUT_FNC1],
  [IAXBR_AUT_DT1],
  [IAXBR_AUT_TM1],
  [IAXBR_AUT_MOD1],
  [IAXBR_AUT_ID2],
  [IAXBR_AUT_TRM2],
  [IAXBR_AUT_FNC2],
  [IAXBR_AUT_DT2],
  [IAXBR_AUT_TM2],
  [IAXBR_AUT_MOD2],
  [IAXBR_TRANS_ID],
  [IAXBR_EFF_DT],
  [IAXBR_EFF_TM],
  [IAXBR_BROKER_FLG],
  [IAXBR_PRINCIPLE],
  [IAXBR_GST_FLG],
  [IAXBR_TYPE_FUND],
  [ZS_SDAV],
  [DEFUNCT],
  [HASALLOW],
  [PROD_LIST],
  [GRP_LIST]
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
