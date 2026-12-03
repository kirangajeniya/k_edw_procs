-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIAXMMODL

create procedure [sp_MSins_dboIAXMMODL]
    @c1 varchar(20),
    @c2 varchar(256),
    @c3 varchar(16),
    @c4 varchar(16),
    @c5 varchar(4),
    @c6 numeric(3,0),
    @c7 numeric(4,0),
    @c8 varchar(4),
    @c9 varchar(12),
    @c10 numeric(5,2),
    @c11 varchar(4),
    @c12 varchar(12),
    @c13 varchar(4),
    @c14 varchar(10),
    @c15 varchar(1),
    @c16 varchar(20),
    @c17 varchar(64),
    @c18 varchar(1),
    @c19 varchar(1),
    @c20 varchar(5),
    @c21 varchar(2000),
    @c22 varchar(2000),
    @c23 varchar(256),
    @c24 varchar(4)
as
begin  
 insert into [FGEN_SG].[IAXMMODL] (
  [IAXMD_MODEL],
  [IAXMD_MODEL_DESC],
  [IAXMD_MAKE],
  [IAXMD_BODY_TP],
  [IAXMD_VEH_CL],
  [IAXMD_SEAT_CAP],
  [IAXMD_CAP_CC],
  [IAXMD_CAP_UOM],
  [IAXMD_CAP_FAC],
  [IAXMD_GVW_TON],
  [IAXMD_GVW_UOM],
  [IAXMD_GVW_FAC],
  [IAXMD_AOA_STAT_CD],
  [ZS_SDAV],
  [IAXMD_AIRBAG_FLG],
  [IACOD_USER_MODEL],
  [IAXMD_OTHER_FLG],
  [IAXMD_OBSOLETE],
  [DEFUNCT],
  [HASALLOW],
  [GRP_LIST],
  [PROD_LIST],
  [IAXMD_MODEL_DESC2],
  [IAXMD_MODEL_YEAR]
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
  @c24 ) 
end  
