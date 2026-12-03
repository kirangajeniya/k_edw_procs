-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboFICC_M_CHDR

create procedure [sp_MSupd_dboFICC_M_CHDR]
  @c1 varchar(16) = NULL,
  @c2 varchar(2) = NULL,
  @c3 varchar(1) = NULL,
  @c4 varchar(1) = NULL,
  @c5 varchar(4) = NULL,
  @c6 numeric(6,0) = NULL,
  @c7 varchar(8) = NULL,
  @c8 varchar(1) = NULL,
  @c9 varchar(8) = NULL,
  @c10 varchar(4) = NULL,
  @c11 varchar(200) = NULL,
  @c12 varchar(4) = NULL,
  @c13 varchar(20) = NULL,
  @c14 numeric(6,0) = NULL,
  @c15 varchar(8) = NULL,
  @c16 varchar(15) = NULL,
  @c17 varchar(15) = NULL,
  @c18 varchar(4) = NULL,
  @c19 varchar(12) = NULL,
  @c20 varchar(90) = NULL,
  @c21 varchar(90) = NULL,
  @c22 varchar(1) = NULL,
  @c23 varchar(16) = NULL,
  @c24 varchar(3) = NULL,
  @c25 varchar(2) = NULL,
  @c26 varchar(5) = NULL,
  @c27 varchar(2) = NULL,
  @c28 varchar(2) = NULL,
  @c29 varchar(12) = NULL,
  @c30 varchar(4) = NULL,
  @c31 varchar(4) = NULL,
  @c32 varchar(4) = NULL,
  @c33 varchar(12) = NULL,
  @c34 varchar(1) = NULL,
  @c35 numeric(21,6) = NULL,
  @c36 numeric(6,0) = NULL,
  @c37 numeric(6,0) = NULL,
  @c38 varchar(12) = NULL,
  @c39 varchar(12) = NULL,
  @c40 varchar(12) = NULL,
  @c41 varchar(12) = NULL,
  @c42 varchar(12) = NULL,
  @c43 varchar(2000) = NULL,
  @c44 varchar(1) = NULL,
  @c45 varchar(1) = NULL,
  @c46 varchar(1) = NULL,
  @c47 varchar(1) = NULL,
  @c48 varchar(1) = NULL,
  @c49 varchar(1) = NULL,
  @c50 varchar(2) = NULL,
  @c51 varchar(1) = NULL,
  @c52 varchar(1) = NULL,
  @c53 varchar(1) = NULL,
  @c54 varchar(12) = NULL,
  @c55 varchar(12) = NULL,
  @c56 varchar(30) = NULL,
  @c57 varchar(2) = NULL,
  @c58 varchar(4) = NULL,
  @c59 numeric(21,6) = NULL,
  @c60 varchar(20) = NULL,
  @c61 varchar(4) = NULL,
  @c62 varchar(4) = NULL,
  @c63 varchar(4) = NULL,
  @c64 varchar(1) = NULL,
  @c65 varchar(1) = NULL,
  @c66 varchar(40) = NULL,
  @c67 varchar(4) = NULL,
  @c68 varchar(40) = NULL,
  @c69 varchar(1) = NULL,
  @c70 varchar(40) = NULL,
  @c71 varchar(20) = NULL,
  @c72 varchar(8) = NULL,
  @c73 varchar(4) = NULL,
  @c74 varchar(4) = NULL,
  @c75 varchar(4) = NULL,
  @c76 varchar(1) = NULL,
  @c77 varchar(4) = NULL,
  @c78 numeric(10,7) = NULL,
  @c79 numeric(14,6) = NULL,
  @c80 numeric(14,6) = NULL,
  @c81 numeric(14,6) = NULL,
  @c82 varchar(1) = NULL,
  @c83 varchar(20) = NULL,
  @c84 varchar(4) = NULL,
  @c85 numeric(21,6) = NULL,
  @c86 varchar(1) = NULL,
  @c87 varchar(1) = NULL,
  @c88 varchar(2) = NULL,
  @c89 varchar(4) = NULL,
  @c90 numeric(6,0) = NULL,
  @c91 numeric(6,0) = NULL,
  @c92 varchar(1) = NULL,
  @c93 varchar(16) = NULL,
  @c94 varchar(16) = NULL,
  @c95 varchar(1) = NULL,
  @c96 varchar(4) = NULL,
  @c97 numeric(21,6) = NULL,
  @c98 varchar(8) = NULL,
  @c99 varchar(30) = NULL,
  @c100 varchar(30) = NULL,
  @c101 varchar(30) = NULL,
  @c102 varchar(30) = NULL,
  @c103 numeric(6,0) = NULL,
  @c104 numeric(10,7) = NULL,
  @c105 varchar(1) = NULL,
  @c106 varchar(500) = NULL,
  @c107 varchar(500) = NULL,
  @c108 varchar(500) = NULL,
  @c109 varchar(500) = NULL,
  @c110 varchar(500) = NULL,
  @c111 varchar(2) = NULL,
  @c112 varchar(120) = NULL,
  @c113 datetime2(0) = NULL,
  @c114 datetime2(0) = NULL,
  @c115 datetime2(0) = NULL,
  @c116 datetime2(0) = NULL,
  @c117 numeric(3,0) = NULL,
  @c118 numeric(6,0) = NULL,
  @c119 char(1) = NULL,
  @c120 numeric(10,7) = NULL,
  @c121 varchar(1) = NULL,
  @c122 varchar(4) = NULL,
  @c123 char(1) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc2 varchar(4) = NULL,
  @bitmap binary(16)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,8,1) & 16 = 16)  begin 
update [FGEN_SG].[FICC_M_CHDR] set
  [CLAIMNO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [CLAIMNO] end,
  [CLAIMSTATUSCD] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [CLAIMSTATUSCD] end,
  [CLAIMSTAGE] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [CLAIMSTAGE] end,
  [NOTICETYPE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [NOTICETYPE] end,
  [NOTICEBY] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [NOTICEBY] end,
  [NOTICEDATE] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [NOTICEDATE] end,
  [NOTICETIME] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [NOTICETIME] end,
  [NOTICENUMMETHOD] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [NOTICENUMMETHOD] end,
  [NOTICESERIES] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [NOTICESERIES] end,
  [RISKTYPE] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [RISKTYPE] end,
  [RISKID] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [RISKID] end,
  [CROSSREFTYPE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [CROSSREFTYPE] end,
  [CROSSREFNO] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [CROSSREFNO] end,
  [LOSSDATE] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [LOSSDATE] end,
  [LOSSTIME] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [LOSSTIME] end,
  [STATECD] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [STATECD] end,
  [CITYCD] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [CITYCD] end,
  [LOCATIONCODE] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [LOCATIONCODE] end,
  [CLIENTCD] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [CLIENTCD] end,
  [POLHOLDERNAME] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [POLHOLDERNAME] end,
  [CLAIMANTNAME] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [CLAIMANTNAME] end,
  [CATAGERYCD] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [CATAGERYCD] end,
  [POLICYNO] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [POLICYNO] end,
  [ENDTNO] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [ENDTNO] end,
  [ALTNO] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [ALTNO] end,
  [ITEMNO] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [ITEMNO] end,
  [SECTIONNO] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [SECTIONNO] end,
  [RBGNO] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [RBGNO] end,
  [POLICYCLIENTCD] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [POLICYCLIENTCD] end,
  [CLAUSECD] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [CLAUSECD] end,
  [BRANCHCD] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [BRANCHCD] end,
  [PRODUCTCD] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [PRODUCTCD] end,
  [AGENTCD] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [AGENTCD] end,
  [COINSURANCE] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [COINSURANCE] end,
  [OSPREMAMT] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [OSPREMAMT] end,
  [POLFROMDATE] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [POLFROMDATE] end,
  [POLTODATE] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [POLTODATE] end,
  [OTHERPARTY1] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [OTHERPARTY1] end,
  [OTHERPARTY2] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [OTHERPARTY2] end,
  [OTHERPARTY3] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [OTHERPARTY3] end,
  [OTHERPARTY4] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [OTHERPARTY4] end,
  [ORAGENTCD] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [ORAGENTCD] end,
  [LOSSPART] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [LOSSPART] end,
  [TOTALLOSS] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [TOTALLOSS] end,
  [DEATH] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [DEATH] end,
  [COMMONLAW] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [COMMONLAW] end,
  [ACCIDENT] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [ACCIDENT] end,
  [KOK] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [KOK] end,
  [LEGAL] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [LEGAL] end,
  [LEGALSTATUS] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [LEGALSTATUS] end,
  [SALVAGE] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [SALVAGE] end,
  [CLAIM100X] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [CLAIM100X] end,
  [CASHLESS] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [CASHLESS] end,
  [SURVEYORCD] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [SURVEYORCD] end,
  [CLAIMANTCD] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [CLAIMANTCD] end,
  [OPERATORID] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [OPERATORID] end,
  [RENEWALSTATUSCD] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [RENEWALSTATUSCD] end,
  [ESTIMATECURCD] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [ESTIMATECURCD] end,
  [ESTIMATEAMT] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [ESTIMATEAMT] end,
  [ENQKEY] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [ENQKEY] end,
  [MVMTNO] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [MVMTNO] end,
  [NATURE_OF_CLAIM] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [NATURE_OF_CLAIM] end,
  [CATASTROPHECODE] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [CATASTROPHECODE] end,
  [ORPHANFLAG] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [ORPHANFLAG] end,
  [LOB] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [LOB] end,
  [ACCIDENTPROVINCE] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [ACCIDENTPROVINCE] end,
  [CLAIMTYPE] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [CLAIMTYPE] end,
  [DISEASE] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [DISEASE] end,
  [INJURY] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [INJURY] end,
  [STAFF] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [STAFF] end,
  [ICNUMBER] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [ICNUMBER] end,
  [TERMCODE] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [TERMCODE] end,
  [PRMCURR] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [PRMCURR] end,
  [SICURR] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [SICURR] end,
  [CLAIMCURR] = case substring(@bitmap,10,1) & 4 when 4 then @c75 else [CLAIMCURR] end,
  [ENDORSEMENTINPROGRESS] = case substring(@bitmap,10,1) & 8 when 8 then @c76 else [ENDORSEMENTINPROGRESS] end,
  [CATASTROPHICTYPE] = case substring(@bitmap,10,1) & 16 when 16 then @c77 else [CATASTROPHICTYPE] end,
  [OURSHAREX] = case substring(@bitmap,10,1) & 32 when 32 then @c78 else [OURSHAREX] end,
  [SICURR_RATE] = case substring(@bitmap,10,1) & 64 when 64 then @c79 else [SICURR_RATE] end,
  [CLAIMCURR_RATE] = case substring(@bitmap,10,1) & 128 when 128 then @c80 else [CLAIMCURR_RATE] end,
  [PRMCURR_RATE] = case substring(@bitmap,11,1) & 1 when 1 then @c81 else [PRMCURR_RATE] end,
  [COINSURANCETYPE] = case substring(@bitmap,11,1) & 2 when 2 then @c82 else [COINSURANCETYPE] end,
  [THEIR_REF_NO] = case substring(@bitmap,11,1) & 4 when 4 then @c83 else [THEIR_REF_NO] end,
  [UWYEAR] = case substring(@bitmap,11,1) & 8 when 8 then @c84 else [UWYEAR] end,
  [SIAMT] = case substring(@bitmap,11,1) & 16 when 16 then @c85 else [SIAMT] end,
  [ORPHANCLAIMS] = case substring(@bitmap,11,1) & 32 when 32 then @c86 else [ORPHANCLAIMS] end,
  [CONVERSIONFLAG] = case substring(@bitmap,11,1) & 64 when 64 then @c87 else [CONVERSIONFLAG] end,
  [RITYPE] = case substring(@bitmap,11,1) & 128 when 128 then @c88 else [RITYPE] end,
  [BASECURR] = case substring(@bitmap,12,1) & 1 when 1 then @c89 else [BASECURR] end,
  [ITEMFROMDATE] = case substring(@bitmap,12,1) & 2 when 2 then @c90 else [ITEMFROMDATE] end,
  [ITEMTODATE] = case substring(@bitmap,12,1) & 4 when 4 then @c91 else [ITEMTODATE] end,
  [PRM100X] = case substring(@bitmap,12,1) & 8 when 8 then @c92 else [PRM100X] end,
  [MASTERPOLICYNO] = case substring(@bitmap,12,1) & 16 when 16 then @c93 else [MASTERPOLICYNO] end,
  [DECLARATIONNO] = case substring(@bitmap,12,1) & 32 when 32 then @c94 else [DECLARATIONNO] end,
  [CLAIM_CD_FLAG] = case substring(@bitmap,12,1) & 64 when 64 then @c95 else [CLAIM_CD_FLAG] end,
  [SECTIONCLASS] = case substring(@bitmap,12,1) & 128 when 128 then @c96 else [SECTIONCLASS] end,
  [OSPREMBASE] = case substring(@bitmap,13,1) & 1 when 1 then @c97 else [OSPREMBASE] end,
  [REGISTRATIONTIME] = case substring(@bitmap,13,1) & 2 when 2 then @c98 else [REGISTRATIONTIME] end,
  [REGISTRATIONOPERATOR] = case substring(@bitmap,13,1) & 4 when 4 then @c99 else [REGISTRATIONOPERATOR] end,
  [CLOSEOPERATOR] = case substring(@bitmap,13,1) & 8 when 8 then @c100 else [CLOSEOPERATOR] end,
  [REOPENOPERATOR] = case substring(@bitmap,13,1) & 16 when 16 then @c101 else [REOPENOPERATOR] end,
  [GENERALCHANGEOPERATOR] = case substring(@bitmap,13,1) & 32 when 32 then @c102 else [GENERALCHANGEOPERATOR] end,
  [POLMAINTENANCEDATE] = case substring(@bitmap,13,1) & 64 when 64 then @c103 else [POLMAINTENANCEDATE] end,
  [OLDOURSHAREX] = case substring(@bitmap,13,1) & 128 when 128 then @c104 else [OLDOURSHAREX] end,
  [CLOSECLAIMFLAG] = case substring(@bitmap,14,1) & 1 when 1 then @c105 else [CLOSECLAIMFLAG] end,
  [DEDUCTIBLETXT1] = case substring(@bitmap,14,1) & 2 when 2 then @c106 else [DEDUCTIBLETXT1] end,
  [DEDUCTIBLETXT2] = case substring(@bitmap,14,1) & 4 when 4 then @c107 else [DEDUCTIBLETXT2] end,
  [DEDUCTIBLETXT3] = case substring(@bitmap,14,1) & 8 when 8 then @c108 else [DEDUCTIBLETXT3] end,
  [DEDUCTIBLETXT4] = case substring(@bitmap,14,1) & 16 when 16 then @c109 else [DEDUCTIBLETXT4] end,
  [DEDUCTIBLETXT5] = case substring(@bitmap,14,1) & 32 when 32 then @c110 else [DEDUCTIBLETXT5] end,
  [PROD_SRC] = case substring(@bitmap,14,1) & 64 when 64 then @c111 else [PROD_SRC] end,
  [ACCIDENTLOCATION] = case substring(@bitmap,14,1) & 128 when 128 then @c112 else [ACCIDENTLOCATION] end,
  [REGISTRATIONDATE] = case substring(@bitmap,15,1) & 1 when 1 then @c113 else [REGISTRATIONDATE] end,
  [CLOSEDATE] = case substring(@bitmap,15,1) & 2 when 2 then @c114 else [CLOSEDATE] end,
  [REOPENDATE] = case substring(@bitmap,15,1) & 4 when 4 then @c115 else [REOPENDATE] end,
  [GENERALCHANGEDATE] = case substring(@bitmap,15,1) & 8 when 8 then @c116 else [GENERALCHANGEDATE] end,
  [NOOFCLAIMS] = case substring(@bitmap,15,1) & 16 when 16 then @c117 else [NOOFCLAIMS] end,
  [RECEIPTOFALLDOC] = case substring(@bitmap,15,1) & 32 when 32 then @c118 else [RECEIPTOFALLDOC] end,
  [SUBROGATION] = case substring(@bitmap,15,1) & 64 when 64 then @c119 else [SUBROGATION] end,
  [RECV_CURR_RT] = case substring(@bitmap,15,1) & 128 when 128 then @c120 else [RECV_CURR_RT] end,
  [RECV_CURR_FLAG] = case substring(@bitmap,16,1) & 1 when 1 then @c121 else [RECV_CURR_FLAG] end,
  [RECV_CURR_CD] = case substring(@bitmap,16,1) & 2 when 2 then @c122 else [RECV_CURR_CD] end,
  [VIA_FT] = case substring(@bitmap,16,1) & 4 when 4 then @c123 else [VIA_FT] end   where [CLAIMNO] = @pkc1
  and [MVMTNO] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[MVMTNO] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_M_CHDR]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[FICC_M_CHDR] set
  [CLAIMSTATUSCD] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [CLAIMSTATUSCD] end,
  [CLAIMSTAGE] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [CLAIMSTAGE] end,
  [NOTICETYPE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [NOTICETYPE] end,
  [NOTICEBY] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [NOTICEBY] end,
  [NOTICEDATE] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [NOTICEDATE] end,
  [NOTICETIME] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [NOTICETIME] end,
  [NOTICENUMMETHOD] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [NOTICENUMMETHOD] end,
  [NOTICESERIES] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [NOTICESERIES] end,
  [RISKTYPE] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [RISKTYPE] end,
  [RISKID] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [RISKID] end,
  [CROSSREFTYPE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [CROSSREFTYPE] end,
  [CROSSREFNO] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [CROSSREFNO] end,
  [LOSSDATE] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [LOSSDATE] end,
  [LOSSTIME] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [LOSSTIME] end,
  [STATECD] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [STATECD] end,
  [CITYCD] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [CITYCD] end,
  [LOCATIONCODE] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [LOCATIONCODE] end,
  [CLIENTCD] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [CLIENTCD] end,
  [POLHOLDERNAME] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [POLHOLDERNAME] end,
  [CLAIMANTNAME] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [CLAIMANTNAME] end,
  [CATAGERYCD] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [CATAGERYCD] end,
  [POLICYNO] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [POLICYNO] end,
  [ENDTNO] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [ENDTNO] end,
  [ALTNO] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [ALTNO] end,
  [ITEMNO] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [ITEMNO] end,
  [SECTIONNO] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [SECTIONNO] end,
  [RBGNO] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [RBGNO] end,
  [POLICYCLIENTCD] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [POLICYCLIENTCD] end,
  [CLAUSECD] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [CLAUSECD] end,
  [BRANCHCD] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [BRANCHCD] end,
  [PRODUCTCD] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [PRODUCTCD] end,
  [AGENTCD] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [AGENTCD] end,
  [COINSURANCE] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [COINSURANCE] end,
  [OSPREMAMT] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [OSPREMAMT] end,
  [POLFROMDATE] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [POLFROMDATE] end,
  [POLTODATE] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [POLTODATE] end,
  [OTHERPARTY1] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [OTHERPARTY1] end,
  [OTHERPARTY2] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [OTHERPARTY2] end,
  [OTHERPARTY3] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [OTHERPARTY3] end,
  [OTHERPARTY4] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [OTHERPARTY4] end,
  [ORAGENTCD] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [ORAGENTCD] end,
  [LOSSPART] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [LOSSPART] end,
  [TOTALLOSS] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [TOTALLOSS] end,
  [DEATH] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [DEATH] end,
  [COMMONLAW] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [COMMONLAW] end,
  [ACCIDENT] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [ACCIDENT] end,
  [KOK] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [KOK] end,
  [LEGAL] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [LEGAL] end,
  [LEGALSTATUS] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [LEGALSTATUS] end,
  [SALVAGE] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [SALVAGE] end,
  [CLAIM100X] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [CLAIM100X] end,
  [CASHLESS] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [CASHLESS] end,
  [SURVEYORCD] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [SURVEYORCD] end,
  [CLAIMANTCD] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [CLAIMANTCD] end,
  [OPERATORID] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [OPERATORID] end,
  [RENEWALSTATUSCD] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [RENEWALSTATUSCD] end,
  [ESTIMATECURCD] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [ESTIMATECURCD] end,
  [ESTIMATEAMT] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [ESTIMATEAMT] end,
  [ENQKEY] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [ENQKEY] end,
  [NATURE_OF_CLAIM] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [NATURE_OF_CLAIM] end,
  [CATASTROPHECODE] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [CATASTROPHECODE] end,
  [ORPHANFLAG] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [ORPHANFLAG] end,
  [LOB] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [LOB] end,
  [ACCIDENTPROVINCE] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [ACCIDENTPROVINCE] end,
  [CLAIMTYPE] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [CLAIMTYPE] end,
  [DISEASE] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [DISEASE] end,
  [INJURY] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [INJURY] end,
  [STAFF] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [STAFF] end,
  [ICNUMBER] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [ICNUMBER] end,
  [TERMCODE] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [TERMCODE] end,
  [PRMCURR] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [PRMCURR] end,
  [SICURR] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [SICURR] end,
  [CLAIMCURR] = case substring(@bitmap,10,1) & 4 when 4 then @c75 else [CLAIMCURR] end,
  [ENDORSEMENTINPROGRESS] = case substring(@bitmap,10,1) & 8 when 8 then @c76 else [ENDORSEMENTINPROGRESS] end,
  [CATASTROPHICTYPE] = case substring(@bitmap,10,1) & 16 when 16 then @c77 else [CATASTROPHICTYPE] end,
  [OURSHAREX] = case substring(@bitmap,10,1) & 32 when 32 then @c78 else [OURSHAREX] end,
  [SICURR_RATE] = case substring(@bitmap,10,1) & 64 when 64 then @c79 else [SICURR_RATE] end,
  [CLAIMCURR_RATE] = case substring(@bitmap,10,1) & 128 when 128 then @c80 else [CLAIMCURR_RATE] end,
  [PRMCURR_RATE] = case substring(@bitmap,11,1) & 1 when 1 then @c81 else [PRMCURR_RATE] end,
  [COINSURANCETYPE] = case substring(@bitmap,11,1) & 2 when 2 then @c82 else [COINSURANCETYPE] end,
  [THEIR_REF_NO] = case substring(@bitmap,11,1) & 4 when 4 then @c83 else [THEIR_REF_NO] end,
  [UWYEAR] = case substring(@bitmap,11,1) & 8 when 8 then @c84 else [UWYEAR] end,
  [SIAMT] = case substring(@bitmap,11,1) & 16 when 16 then @c85 else [SIAMT] end,
  [ORPHANCLAIMS] = case substring(@bitmap,11,1) & 32 when 32 then @c86 else [ORPHANCLAIMS] end,
  [CONVERSIONFLAG] = case substring(@bitmap,11,1) & 64 when 64 then @c87 else [CONVERSIONFLAG] end,
  [RITYPE] = case substring(@bitmap,11,1) & 128 when 128 then @c88 else [RITYPE] end,
  [BASECURR] = case substring(@bitmap,12,1) & 1 when 1 then @c89 else [BASECURR] end,
  [ITEMFROMDATE] = case substring(@bitmap,12,1) & 2 when 2 then @c90 else [ITEMFROMDATE] end,
  [ITEMTODATE] = case substring(@bitmap,12,1) & 4 when 4 then @c91 else [ITEMTODATE] end,
  [PRM100X] = case substring(@bitmap,12,1) & 8 when 8 then @c92 else [PRM100X] end,
  [MASTERPOLICYNO] = case substring(@bitmap,12,1) & 16 when 16 then @c93 else [MASTERPOLICYNO] end,
  [DECLARATIONNO] = case substring(@bitmap,12,1) & 32 when 32 then @c94 else [DECLARATIONNO] end,
  [CLAIM_CD_FLAG] = case substring(@bitmap,12,1) & 64 when 64 then @c95 else [CLAIM_CD_FLAG] end,
  [SECTIONCLASS] = case substring(@bitmap,12,1) & 128 when 128 then @c96 else [SECTIONCLASS] end,
  [OSPREMBASE] = case substring(@bitmap,13,1) & 1 when 1 then @c97 else [OSPREMBASE] end,
  [REGISTRATIONTIME] = case substring(@bitmap,13,1) & 2 when 2 then @c98 else [REGISTRATIONTIME] end,
  [REGISTRATIONOPERATOR] = case substring(@bitmap,13,1) & 4 when 4 then @c99 else [REGISTRATIONOPERATOR] end,
  [CLOSEOPERATOR] = case substring(@bitmap,13,1) & 8 when 8 then @c100 else [CLOSEOPERATOR] end,
  [REOPENOPERATOR] = case substring(@bitmap,13,1) & 16 when 16 then @c101 else [REOPENOPERATOR] end,
  [GENERALCHANGEOPERATOR] = case substring(@bitmap,13,1) & 32 when 32 then @c102 else [GENERALCHANGEOPERATOR] end,
  [POLMAINTENANCEDATE] = case substring(@bitmap,13,1) & 64 when 64 then @c103 else [POLMAINTENANCEDATE] end,
  [OLDOURSHAREX] = case substring(@bitmap,13,1) & 128 when 128 then @c104 else [OLDOURSHAREX] end,
  [CLOSECLAIMFLAG] = case substring(@bitmap,14,1) & 1 when 1 then @c105 else [CLOSECLAIMFLAG] end,
  [DEDUCTIBLETXT1] = case substring(@bitmap,14,1) & 2 when 2 then @c106 else [DEDUCTIBLETXT1] end,
  [DEDUCTIBLETXT2] = case substring(@bitmap,14,1) & 4 when 4 then @c107 else [DEDUCTIBLETXT2] end,
  [DEDUCTIBLETXT3] = case substring(@bitmap,14,1) & 8 when 8 then @c108 else [DEDUCTIBLETXT3] end,
  [DEDUCTIBLETXT4] = case substring(@bitmap,14,1) & 16 when 16 then @c109 else [DEDUCTIBLETXT4] end,
  [DEDUCTIBLETXT5] = case substring(@bitmap,14,1) & 32 when 32 then @c110 else [DEDUCTIBLETXT5] end,
  [PROD_SRC] = case substring(@bitmap,14,1) & 64 when 64 then @c111 else [PROD_SRC] end,
  [ACCIDENTLOCATION] = case substring(@bitmap,14,1) & 128 when 128 then @c112 else [ACCIDENTLOCATION] end,
  [REGISTRATIONDATE] = case substring(@bitmap,15,1) & 1 when 1 then @c113 else [REGISTRATIONDATE] end,
  [CLOSEDATE] = case substring(@bitmap,15,1) & 2 when 2 then @c114 else [CLOSEDATE] end,
  [REOPENDATE] = case substring(@bitmap,15,1) & 4 when 4 then @c115 else [REOPENDATE] end,
  [GENERALCHANGEDATE] = case substring(@bitmap,15,1) & 8 when 8 then @c116 else [GENERALCHANGEDATE] end,
  [NOOFCLAIMS] = case substring(@bitmap,15,1) & 16 when 16 then @c117 else [NOOFCLAIMS] end,
  [RECEIPTOFALLDOC] = case substring(@bitmap,15,1) & 32 when 32 then @c118 else [RECEIPTOFALLDOC] end,
  [SUBROGATION] = case substring(@bitmap,15,1) & 64 when 64 then @c119 else [SUBROGATION] end,
  [RECV_CURR_RT] = case substring(@bitmap,15,1) & 128 when 128 then @c120 else [RECV_CURR_RT] end,
  [RECV_CURR_FLAG] = case substring(@bitmap,16,1) & 1 when 1 then @c121 else [RECV_CURR_FLAG] end,
  [RECV_CURR_CD] = case substring(@bitmap,16,1) & 2 when 2 then @c122 else [RECV_CURR_CD] end,
  [VIA_FT] = case substring(@bitmap,16,1) & 4 when 4 then @c123 else [VIA_FT] end   where [CLAIMNO] = @pkc1
  and [MVMTNO] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[MVMTNO] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_M_CHDR]', @param2=@primarykey_text   End
end 
end 
