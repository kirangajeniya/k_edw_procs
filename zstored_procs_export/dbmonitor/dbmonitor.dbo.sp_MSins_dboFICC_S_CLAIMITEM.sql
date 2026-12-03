-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboFICC_S_CLAIMITEM

create procedure [sp_MSins_dboFICC_S_CLAIMITEM]
    @c1 varchar(16),
    @c2 varchar(70),
    @c3 varchar(70),
    @c4 varchar(70),
    @c5 varchar(70),
    @c6 varchar(4),
    @c7 varchar(16),
    @c8 varchar(40),
    @c9 numeric(21,6),
    @c10 varchar(30),
    @c11 varchar(12),
    @c12 numeric(3,0),
    @c13 numeric(21,6),
    @c14 varchar(5),
    @c15 varchar(2),
    @c16 varchar(2),
    @c17 varchar(15),
    @c18 varchar(3),
    @c19 varchar(4),
    @c20 varchar(4),
    @c21 varchar(4),
    @c22 varchar(4),
    @c23 varchar(12),
    @c24 varchar(4),
    @c25 varchar(4),
    @c26 varchar(4),
    @c27 varchar(4),
    @c28 varchar(4),
    @c29 varchar(8),
    @c30 float,
    @c31 varchar(12),
    @c32 varchar(4),
    @c33 varchar(30),
    @c34 varchar(30),
    @c35 varchar(3),
    @c36 varchar(30),
    @c37 varchar(30),
    @c38 varchar(30),
    @c39 varchar(4),
    @c40 varchar(2),
    @c41 varchar(20),
    @c42 numeric(21,6),
    @c43 varchar(255),
    @c44 varchar(70),
    @c45 varchar(3),
    @c46 numeric(21,6)
as
begin  
 insert into [FGEN_SG].[FICC_S_CLAIMITEM] (
  [CLAIMNO],
  [LINE1],
  [LINE2],
  [LINE3],
  [LINE4],
  [RISKCATEGORY],
  [BLOCK],
  [BENEFICIARY],
  [SIVALUE],
  [WARRANTY],
  [OTHERPARTY],
  [AGELIMIT],
  [DEDUCTIBLE],
  [ITEMNO],
  [SECTIONNO],
  [RBG],
  [IC_NO],
  [SUBJ_SEQ_NO],
  [DISEASE_CD],
  [PA_JOB],
  [PA_TRADE],
  [PA_OCCUP_CL],
  [PA_CD],
  [MA_SHIP_CL],
  [MA_PACK_CD],
  [MA_VOY_TP],
  [WC_TRADE_CD],
  [FR_BLD],
  [FR_OCCUP_CD],
  [MR_DRV_AGE],
  [MR_DRV_CD],
  [MR_YR_MFR],
  [MR_MODEL],
  [MR_MAKE],
  [PA_AGE],
  [VEHICLENO],
  [ENGINENO],
  [CHASSISNO],
  [JOB_CATEGORY],
  [MR_DRV_NO],
  [DEDUCTIBLE_CD],
  [SIBASEVALUE],
  [DEDUCTIBLE_DESC],
  [LINE5],
  [ENDTNO],
  [EML]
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
  @c41,
  @c42,
  @c43,
  @c44,
  @c45,
  @c46 ) 
end  
