-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIAXMMCTP

create procedure [sp_MSins_dboIAXMMCTP]
    @c1 varchar(4),
    @c2 varchar(256),
    @c3 varchar(30),
    @c4 varchar(8),
    @c5 varchar(8),
    @c6 numeric(6,0),
    @c7 numeric(6,0),
    @c8 varchar(1),
    @c9 varchar(3),
    @c10 varchar(8),
    @c11 varchar(8),
    @c12 numeric(6,0),
    @c13 numeric(6,0),
    @c14 varchar(1),
    @c15 varchar(3),
    @c16 varchar(8),
    @c17 varchar(8),
    @c18 numeric(6,0),
    @c19 numeric(6,0),
    @c20 varchar(1),
    @c21 numeric(12,0),
    @c22 numeric(6,0),
    @c23 numeric(6,0),
    @c24 varchar(10),
    @c25 varchar(20),
    @c26 varchar(20),
    @c27 varchar(20),
    @c28 varchar(20),
    @c29 varchar(20),
    @c30 varchar(20),
    @c31 varchar(20),
    @c32 varchar(20),
    @c33 varchar(20),
    @c34 varchar(20),
    @c35 varchar(20),
    @c36 varchar(20),
    @c37 varchar(256),
    @c38 varchar(1),
    @c39 varchar(5),
    @c40 varchar(2000),
    @c41 varchar(2000)
as
begin  
 insert into [FGEN_SG].[IAXMMCTP] (
  [IAXMT_TP],
  [IAXMT_TP_DC],
  [IAXMT_ENT_ID],
  [IAXMT_ENT_TRM_ID],
  [IAXMT_ENT_FNC_ID],
  [IAXMT_ENT_DT],
  [IAXMT_ENT_TM],
  [IAXMT_ENT_MOD],
  [IAXMT_AUT_ID1],
  [IAXMT_AUT_TRM1],
  [IAXMT_AUT_FNC1],
  [IAXMT_AUT_DT1],
  [IAXMT_AUT_TM1],
  [IAXMT_AUT_MOD1],
  [IAXMT_AUT_ID2],
  [IAXMT_AUT_TRM2],
  [IAXMT_AUT_FNC2],
  [IAXMT_AUT_DT2],
  [IAXMT_AUT_TM2],
  [IAXMT_AUT_MOD2],
  [IAXMT_TRANS_ID],
  [IAXMT_EFF_DT],
  [IAXMT_EFF_TM],
  [ZS_SDAV],
  [ATTRIBUTE1],
  [ATTRIBUTE2],
  [ATTRIBUTE3],
  [ATTRIBUTE4],
  [ATTRIBUTE5],
  [ATTRIBUTE6],
  [ATTRIBUTE7],
  [ATTRIBUTE8],
  [ATTRIBUTE9],
  [ATTRIBUTE10],
  [ATTRIBUTE11],
  [ATTRIBUTE12],
  [IAXMT_TP_DC2],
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
  @c32,
  @c33,
  @c34,
  @c35,
  @c36,
  @c37,
  @c38,
  @c39,
  @c40,
  @c41 ) 
end  
