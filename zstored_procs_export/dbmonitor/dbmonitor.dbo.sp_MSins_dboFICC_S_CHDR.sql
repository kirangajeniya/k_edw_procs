-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboFICC_S_CHDR

create procedure [sp_MSins_dboFICC_S_CHDR]
    @c1 varchar(16),
    @c2 varchar(2),
    @c3 varchar(1),
    @c4 varchar(1),
    @c5 varchar(4),
    @c6 numeric(6,0),
    @c7 varchar(8),
    @c8 varchar(1),
    @c9 varchar(8),
    @c10 varchar(4),
    @c11 varchar(200),
    @c12 varchar(4),
    @c13 varchar(20),
    @c14 numeric(6,0),
    @c15 varchar(8),
    @c16 varchar(15),
    @c17 varchar(15),
    @c18 varchar(4),
    @c19 varchar(12),
    @c20 varchar(90),
    @c21 varchar(1),
    @c22 varchar(16),
    @c23 varchar(3),
    @c24 varchar(2),
    @c25 varchar(5),
    @c26 varchar(2),
    @c27 varchar(2),
    @c28 varchar(12),
    @c29 varchar(4),
    @c30 varchar(4),
    @c31 varchar(4),
    @c32 varchar(256),
    @c33 varchar(12),
    @c34 varchar(1),
    @c35 numeric(21,6),
    @c36 numeric(6,0),
    @c37 numeric(6,0),
    @c38 varchar(12),
    @c39 varchar(12),
    @c40 varchar(12),
    @c41 varchar(12),
    @c42 varchar(12),
    @c43 varchar(2000),
    @c44 varchar(1),
    @c45 varchar(1),
    @c46 varchar(1),
    @c47 varchar(1),
    @c48 varchar(1),
    @c49 varchar(1),
    @c50 varchar(2),
    @c51 varchar(1),
    @c52 varchar(1),
    @c53 varchar(1),
    @c54 varchar(12),
    @c55 varchar(12),
    @c56 varchar(30),
    @c57 varchar(2),
    @c58 varchar(4),
    @c59 numeric(21,6),
    @c60 varchar(20),
    @c61 varchar(4),
    @c62 varchar(4),
    @c63 varchar(1),
    @c64 varchar(1),
    @c65 varchar(40),
    @c66 varchar(4),
    @c67 varchar(40),
    @c68 varchar(1),
    @c69 varchar(40),
    @c70 varchar(20),
    @c71 varchar(8),
    @c72 varchar(30),
    @c73 varchar(12),
    @c74 varchar(12),
    @c75 varchar(4),
    @c76 numeric(6,0),
    @c77 varchar(4),
    @c78 varchar(4),
    @c79 varchar(4),
    @c80 varchar(1),
    @c81 varchar(4),
    @c82 numeric(10,7),
    @c83 numeric(14,6),
    @c84 numeric(14,6),
    @c85 numeric(14,6),
    @c86 varchar(1),
    @c87 varchar(20),
    @c88 varchar(4),
    @c89 numeric(21,6),
    @c90 varchar(1),
    @c91 varchar(1),
    @c92 varchar(2),
    @c93 varchar(4),
    @c94 numeric(6,0),
    @c95 numeric(6,0),
    @c96 varchar(1),
    @c97 varchar(16),
    @c98 varchar(16),
    @c99 varchar(1),
    @c100 varchar(4),
    @c101 numeric(21,6),
    @c102 varchar(8),
    @c103 varchar(30),
    @c104 varchar(30),
    @c105 varchar(30),
    @c106 varchar(30),
    @c107 numeric(6,0),
    @c108 varchar(500),
    @c109 varchar(500),
    @c110 varchar(500),
    @c111 varchar(500),
    @c112 varchar(500),
    @c113 varchar(2),
    @c114 varchar(120),
    @c115 datetime2(0),
    @c116 datetime2(0),
    @c117 datetime2(0),
    @c118 datetime2(0),
    @c119 numeric(3,0),
    @c120 numeric(6,0),
    @c121 char(1)
as
begin  
 insert into [FGEN_SG].[FICC_S_CHDR] (
  [CLAIMNO],
  [CLAIMSTATUSCD],
  [CLAIMSTAGE],
  [NOTICETYPE],
  [NOTICEBY],
  [NOTICEDATE],
  [NOTICETIME],
  [NOTICENUMMETHOD],
  [NOTICESERIES],
  [RISKTYPE],
  [RISKID],
  [CROSSREFTYPE],
  [CROSSREFNO],
  [LOSSDATE],
  [LOSSTIME],
  [STATECD],
  [CITYCD],
  [LOCATIONCODE],
  [CLIENTCD],
  [POLHOLDERNAME],
  [CATAGERYCD],
  [POLICYNO],
  [ENDTNO],
  [ALTNO],
  [ITEMNO],
  [SECTIONNO],
  [RBGNO],
  [POLICYCLIENTCD],
  [CLAUSECD],
  [BRANCHCD],
  [PRODUCTCD],
  [PRODUCTDESC],
  [AGENTCD],
  [COINSURANCE],
  [OSPREMAMT],
  [POLFROMDATE],
  [POLTODATE],
  [OTHERPARTY1],
  [OTHERPARTY2],
  [OTHERPARTY3],
  [OTHERPARTY4],
  [ORAGENTCD],
  [LOSSPART],
  [TOTALLOSS],
  [DEATH],
  [COMMONLAW],
  [ACCIDENT],
  [KOK],
  [LEGAL],
  [LEGALSTATUS],
  [SALVAGE],
  [CLAIM100X],
  [CASHLESS],
  [SURVEYORCD],
  [CLAIMANTCD],
  [OPERATORID],
  [RENEWALSTATUSCD],
  [ESTIMATECURCD],
  [ESTIMATEAMT],
  [ENQKEY],
  [NATURE_OF_CLAIM],
  [CATASTROPHECODE],
  [ORPHANFLAG],
  [LOB],
  [ACCIDENTPROVINCE],
  [CLAIMTYPE],
  [DISEASE],
  [INJURY],
  [STAFF],
  [ICNUMBER],
  [TERMCODE],
  [TPACD],
  [INSUREDCD],
  [RECVRYAGENTCD],
  [LASTHEADERMOVEMENT],
  [MOVEMENTDATE],
  [PRMCURR],
  [SICURR],
  [CLAIMCURR],
  [ENDORSEMENTINPROGRESS],
  [CATASTROPHICTYPE],
  [OURSHAREX],
  [PRMCURR_RATE],
  [CLAIMCURR_RATE],
  [SICURR_RATE],
  [COINSURANCETYPE],
  [THEIR_REF_NO],
  [UWYEAR],
  [SIAMT],
  [ORPHANCLAIMS],
  [CONVERSIONFLAG],
  [RITYPE],
  [BASECURR],
  [ITEMFROMDATE],
  [ITEMTODATE],
  [PRM100X],
  [MASTERPOLICYNO],
  [DECLARATIONNO],
  [CLAIM_CD_FLAG],
  [SECTIONCLASS],
  [OSPREMBASE],
  [REGISTRATIONTIME],
  [REGISTRATIONOPERATOR],
  [CLOSEOPERATOR],
  [REOPENOPERATOR],
  [GENERALCHANGEOPERATOR],
  [POLMAINTENANCEDATE],
  [DEDUCTIBLETXT1],
  [DEDUCTIBLETXT2],
  [DEDUCTIBLETXT3],
  [DEDUCTIBLETXT4],
  [DEDUCTIBLETXT5],
  [PROD_SRC],
  [ACCIDENTLOCATION],
  [REGISTRATIONDATE],
  [CLOSEDATE],
  [REOPENDATE],
  [GENERALCHANGEDATE],
  [NOOFCLAIMS],
  [RECEIPTOFALLDOC],
  [SUBROGATION]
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
  @c46,
  @c47,
  @c48,
  @c49,
  @c50,
  @c51,
  @c52,
  @c53,
  @c54,
  @c55,
  @c56,
  @c57,
  @c58,
  @c59,
  @c60,
  @c61,
  @c62,
  @c63,
  @c64,
  @c65,
  @c66,
  @c67,
  @c68,
  @c69,
  @c70,
  @c71,
  @c72,
  @c73,
  @c74,
  @c75,
  @c76,
  @c77,
  @c78,
  @c79,
  @c80,
  @c81,
  @c82,
  @c83,
  @c84,
  @c85,
  @c86,
  @c87,
  @c88,
  @c89,
  @c90,
  @c91,
  @c92,
  @c93,
  @c94,
  @c95,
  @c96,
  @c97,
  @c98,
  @c99,
  @c100,
  @c101,
  @c102,
  @c103,
  @c104,
  @c105,
  @c106,
  @c107,
  @c108,
  @c109,
  @c110,
  @c111,
  @c112,
  @c113,
  @c114,
  @c115,
  @c116,
  @c117,
  @c118,
  @c119,
  @c120,
  @c121 ) 
end  
