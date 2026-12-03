-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIBMRKCD

create procedure [sp_MSins_dboIBMRKCD]
    @c1 varchar(30),
    @c2 varchar(1),
    @c3 varchar(4),
    @c4 varchar(256),
    @c5 varchar(256),
    @c6 varchar(256),
    @c7 varchar(256),
    @c8 varchar(3),
    @c9 numeric(6,0),
    @c10 varchar(12),
    @c11 varchar(30),
    @c12 varchar(30),
    @c13 numeric(6,0),
    @c14 numeric(17,2),
    @c15 numeric(17,2),
    @c16 varchar(30),
    @c17 varchar(30),
    @c18 varchar(30),
    @c19 varchar(1),
    @c20 varchar(18),
    @c21 numeric(5,2),
    @c22 varchar(1),
    @c23 varchar(18),
    @c24 varchar(1),
    @c25 varchar(18),
    @c26 varchar(1),
    @c27 varchar(18),
    @c28 varchar(10),
    @c29 varchar(1),
    @c30 varchar(5),
    @c31 varchar(2000),
    @c32 varchar(2000),
    @c33 varchar(256)
as
begin  
 insert into [FGEN_SG].[IBMRKCD] (
  [IACOD_RSK],
  [IATYP_RSK_BLK],
  [IACAT_RSK],
  [IADES_RSK1],
  [IADES_RSK2],
  [IADES_RSK3],
  [IADES_RSK4],
  [INNOS_LIMIT],
  [INDTE_LAST_INSP],
  [IANAM_INSP_BY],
  [IADES_INSP_REMKS1],
  [IADES_INSP_REMKS2],
  [INDTE_NEXT_INSP],
  [INAMT_NET_RETN],
  [INAMT_LARGEST_CLAIM_FGU],
  [IADES_CLAIM_NARR1],
  [IADES_CLAIM_NARR2],
  [IADES_CLAIM_NARR3],
  [IACOD_LEVEL1],
  [IACOD_PARENT_BLK1],
  [INPER_EML],
  [IACOD_LEVEL2],
  [IACOD_PARENT_BLK2],
  [IACOD_LEVEL3],
  [IACOD_PARENT_BLK3],
  [IACOD_LEVEL4],
  [IACOD_PARENT_BLK4],
  [ZS_SDAV],
  [DEFUNCT],
  [HASALLOW],
  [GRP_LIST],
  [PROD_LIST],
  [IADES_RSK_ALT]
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
  @c33 ) 
end  
