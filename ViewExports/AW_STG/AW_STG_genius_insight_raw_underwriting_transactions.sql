
CREATE VIEW [genius_insight].[raw_underwriting_transactions]
AS

/**********************************************************************************
**		Name:	[genius_insight].raw_underwriting_transactions
**		Desc:	Used as the source for the genius UW transactions ETL.
**
**		Date:			Author:			Description:
**		----------		-----------		--------------------------------------
**		05/12/2012		Simon Assender	Original Version 
**		
**		Example execution: select * from aw_stg.[genius_insight].raw_underwriting_transactions
**
**********************************************************************************/

SELECT					  zume.meporf AS PolicyRef, --for testing
						/*CAST(ZSE2.E2MANU AS VARCHAR(6)) + CAST(ZSE2.E2MASE  AS VARCHAR(6)) + CAST(ZSE2.E2MAEO  AS VARCHAR(6)) + CAST(ZSE2.E2RKRS  AS VARCHAR(6)) + CAST(ZSE2.E2SDSQ  AS VARCHAR(6)) + CAST(ZSE2.E2SFEN 
						 AS VARCHAR(6)) + CAST(ZSE2.E2CVSQ  AS VARCHAR(6)) + CAST(ZSE2.E2CVEN  AS VARCHAR(6)) + CAST(ZSE3.E3E0CD  AS VARCHAR(6)) + CAST(ZSE3.E3E6CD AS varchar(6)) AS external_key
						 */
						 CAST(ZSE5.E5MINB AS VARCHAR(9)) + /*CAST(ZSE3.E3AMCD AS VARCHAR(3))*/ + CAST(tt.transaction_type_mapping_key AS VARCHAR(6)) + cast(ZSE3.E3E0CD AS varchar(9)) 
						 + cast(ZSE3.E3E2CD AS varchar(3)) + cast(ZSE3.E3E3CD AS varchar(3)) + cast(ZSE3.E3E6CD AS varchar(3))
						 + CAST(ZSE3.E3SPPN AS VARCHAR(8)) AS external_key --CHANGE THE PARTICIPANT TO THE KEY FROM THE TABLE WHEN CREATED.
						 
						, CAST(ZSE5.E5MINB AS VARCHAR(9)) + cast(ZSE3.E3E0CD AS varchar(9)) 
						  + cast(ZSE3.E3E2CD AS varchar(3)) + cast(ZSE3.E3E3CD AS varchar(3)) + cast(ZSE3.E3E6CD AS varchar(3)) AS stats_external_key
						 
						, CAST(CAST(ZSE2.E2MANU AS VARCHAR(6)) + CAST(ZSE2.E2MASE AS VARCHAR(3)) AS BIGINT) AS external_policy_key
						, CAST(CAST(ZSE2.E2MANU AS VARCHAR(6)) + CAST(ZSE2.E2MASE AS VARCHAR(3)) + CAST(ZSE2.E2RKRS AS VARCHAR(2)) AS BIGINT) AS external_section_key
						, CAST(CAST(ZSE2.E2MANU AS VARCHAR(6)) + CAST(ZSE2.E2MASE AS VARCHAR(3)) + CAST(ZSE2.E2RKRS AS VARCHAR(2)) + CAST(ISNULL(ZSE2.E2SDSQ,'') AS VARCHAR(3)) AS BIGINT) AS external_section_detail_key
						, CAST(CAST(ZSE2.E2MANU AS VARCHAR(6)) + CAST(ZSE2.E2MASE AS VARCHAR(3)) + CAST(ZSE2.E2RKRS AS VARCHAR(2)) + CAST(ISNULL(ZSE2.E2SDSQ,'') AS VARCHAR(3)) + CAST(ZSE2.E2CVSQ AS VARCHAR(3)) AS BIGINT) AS external_coverage_key
						, isnull(ZSE2.E2MAEO, '000') + ISNULL(ZSE2.E2CVEN, '000') AS external_section_detail_endorsement_number
						, ZSE2.E2MANU as master_number
						, ZSE2.E2MASE as master_sequence
						, ZSE2.E2MAEO  as endorsement_number
						, ZSE2.E2RKRS  as section_sequence
						, ZSE2.E2SXCD  as layer_cd
						, ZSE2.E2SDSQ  as section_detail_sequence
						, ZSE2.E2SFEN  as section_detail_endorsement_number
						, ZSE2.E2CVSQ  as coverage_sequence
						, ZSE2.E2CVEN  as coverage_endorsement_number
						, ZSE3.E3E0CD  as stats_header_sequence
						, ZSE3.E3E6CD  as stats_posting_sequence
						, ZSE5.E5TRRF  as transaction_type_code -- link this to transaction type mapping table
						, ZSE5.E5RXST as  journal_type_code
						, ZSE5.E5GRII as  gross_RI_flag
						, ZSE5.E5E0F8  as transaction_origin_flag
						, ZSE3.E3AMCD  as INCAS_amount_code
						, ICRUREP.IAPRFG  as INCAS_premium_flag
						, ICRUREP.IADOSQ  as INCAS_accumulation_sequence
						, ZSE3.E3SPPN  as participant_code
						, ZSE3.E3SPSP  as participant_share_of_whole
						, ZUSP.SPSPSL AS signed_line_percentage
						, ZUSP.SPSPES AS estimated_signed_line_percentage
						, ZSE3.E3E3A1  as transaction_amount_orig
						, ZSE3.E3E3A2  as transaction_amount_USD
						--, ZSE3.E3E4CD  as [GGNStatsRISequence]
						, ZSE4.E4RIMN  as RI_master_number -- this tells us if it is ceded out
						, ZSE4.E4RIMS  as RI_master_sequence
						, ZSE4.E4RISS  as RI_section_sequence
						, ZSE4.E4RIFC  as RI_internal_master_type
						, ZSE4.E4SSRI  as RI_level_flag	
						, CAST(AW_STG.dbo.century_date_format_to_date(ZSE5.E5FGTD) AS DATE) AS transaction_date
						, CAST(AW_STG.dbo.century_date_format_to_date(ZSE5.E5DJD1) AS DATE) AS entry_date
						, ZSE0.E0DJQ1  as entry_time
						, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 5) + '01')), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 5) + '01')), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 5) + '01')), 2) AS accounting_date
						, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FCRP), 2, 5) + '01')), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FCRP), 2, 5) + '01')), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FCRP), 2, 5) + '01')), 2) AS reporting_date
						, ZSE5.E5M1CD  as original_currency_code
						, ZSE5.E5TARN  as exchange_rate
						, CONVERT(int, ZSE5.E5TAQV) AS audit_number
						, CAST(AW_STG.dbo.century_date_format_to_date(ZSE1.E1E1D1) AS DATE) AS accounted_from_date
						, CAST(AW_STG.dbo.century_date_format_to_date(ZSE1.E1E1D2) AS DATE) as accounted_to_date
						, RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 6))), 2) + '/20' + LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 6))), 4), 2) as accounting_period
						, ZSE5.E5MINB as stats_ledger_sequence
						, ZSE3.E3E2CD  as stats_section_sequence
						, ZSE3.E3E3CD  as  stats_amount_sequence
       					--, ZSE0.E0E0N2  as  original_broker_code
						, ZSE5.E5BRNC  as transaction_broker_code
						, ZSE5.E5CNCD  as  transaction_insurer_code
						, ZSE5.E5N1CD  as  transaction_assured_code
						--, ZSE5.E5NRGU  as  NarrativeGroupCode
						-- Accounts Measures
						--, ZSE5.E5TAQR  as  TransactionRef1
						--, ZSE5.E5TAQS  as TransactionRef2
						, convert(decimal(15,4),ZSE5.E5TARC) as closed_amount_original -- these values are the sum of all the ceded values across all coverages on that section detail.
						--, convert(decimal(15,4),ZSE5.E5TARA) AS closed_amount_accounting
						, convert(decimal(15,4),ZSE5.E5TARH) AS total_allocated_amount_original 
						, convert(decimal(15,4),ZSE5.E5TARE) AS total_allocated_amount_USD 
						, ZSE5.E5TARI  as  allocation_status -- this is telling us if we have received all the money (or partially received)
															 -- this is the only thing that should be updated on transaction by transaction basis
	-- LOB Code 
						, ZSE2.E2C2CD  as  lob_code
						, ZHC2.C2C2DS  as  lob
	
FROM 

AW_SRC.[genius_insight].ZSE1DF00_StatisticsHeaderAC ZSE1 
INNER JOIN  AW_SRC.[genius_insight].ZSE0DF00_StatisticsHeader ZSE0 
	ON ZSE1.E1E0CD = ZSE0.E0E0CD
	
INNER JOIN  AW_SRC.[genius_insight].ZSE2DF00_StatisticsSection ZSE2 
	ON ZSE0.E0E0CD = ZSE2.E2E0CD 
 
LEFT JOIN  AW_SRC.[genius_insight].ZHC2DF00_Class2 ZHC2 
	ON ZSE2.E2C2CD = ZHC2.C2C2CD 

RIGHT JOIN AW_SRC.[genius_insight].ICRUREP_INCASRevenueCode ICRUREP 

RIGHT JOIN  AW_SRC.[genius_insight].ZSE3DF00_StatisticsAmount ZSE3 
	ON ICRUREP.IAAMCD = ZSE3.E3AMCD 
	ON ZSE2.E2E2CD = ZSE3.E3E2CD 
	AND  ZSE2.E2E0CD = ZSE3.E3E0CD 

LEFT JOIN  AW_SRC.[genius_insight].ZSE4DF00_StatisticsRI ZSE4 
	ON ZSE3.E3E4CD = ZSE4.E4E4CD 
	AND ZSE3.E3E2CD = ZSE4.E4E2CD 
	AND ZSE3.E3E0CD = ZSE4.E4E0CD 
            
LEFT JOIN   AW_SRC.[genius_insight].ZSE5DF00_StatisticsPosting ZSE5 
	ON ZSE5.E5E0CD = ZSE3.E3E0CD 
	AND ZSE5.E5E6CD = ZSE3.E3E6CD 

LEFT JOIN  AW_SRC.[genius_insight].ZUMEDF00_MasterEndorsement ZUME 
	ON ZSE2.E2MANU=ZUME.MEMANU 
	AND ZSE2.E2MASE=ZUME.MEMASE 
	AND ZSE2.E2MAEO=ZUME.MEEDNO

LEFT JOIN AW_SRC.[genius_insight].ZUGSDF00_ParticipationGroup ZUGS			--// consider joining this directly to ZUMA/ZUME
	ON ZUME.MEMANU = ZUGS.GSMANU
	AND ZUME.MEMASE = ZUGS.GSMASE	
										--
LEFT JOIN AW_SRC.[genius_insight].ZUGPDF00_ParticipationGroupVers ZUGP
	ON ZUGS.GSGSGN = ZUGP.GPGSGN	
										--
LEFT JOIN AW_SRC.[genius_insight].ZUSPDF00_Participation ZUSP
	ON ZUGP.GPGSGN = ZUSP.SPGSGN
	AND ZUGP.GPGPMT = ZUSP.SPGPMT
	AND ZUGP.GPGPSQ = ZUSP.SPGPSQ	

LEFT JOIN INSIGHT.mapping.transaction_types tt
	ON ZSE3.E3AMCD = tt.transaction_type_code
		
--this will be used to do delta loads
/*
INNER JOIN AW_SRC.[genius_insight].ZWE9DF00 ZWE9 
	ON ZWE9.E9EDFK = CAST(ZSE5.E5TAQV AS VARCHAR(9))
*/	
--end of delta load

WHERE 1=1
AND tt.source_key = 2			--this is here to help make the external key an integer

--and (ZSE3.E3E3F1 <> N'2')		--//WHAT IS THIS?
and (ZSE5.E5RZST = '1') 		--posting entry is complete
AND (ZSE5.E5RXST = '3')			--premium entries only
--OR IAPRFG = 'Y'				--actual premium (i.e. not tax) entries as per the INCAS table	

--AND ZSE4.E4RIMN IS NULL		--not giving us the ceded breakdowns
--AND ZSE5.E5GRII = 1				--giving us the gross only figures (not RI)

--delta
/*
AND ZWE9.E9EDFN = 'ACCOUNTS'
AND CAST(AW_STG.dbo.century_date_format_to_date(ZWE9.E9EDDT) AS DATE) >= ETL.dbo.get_last_data_datetime('mapping.usp_load_genius_raw_underwriting_transactions')
*/

--//until delta loading switched on
--AND CAST(AW_STG.dbo.century_date_format_to_date(ZSE5.E5DJD1) AS DATE) >= ETL.dbo.get_last_data_datetime('mapping.usp_load_genius_raw_underwriting_transactions')
AND CAST(AW_STG.dbo.century_date_format_to_date(ZSE5.E5DJD1) AS DATE) = '2012-11-01'

--// For Testing

--AND ZSE5.E5MINB = 268172716
--AND memase = 004
--AND ZSE4.E4RIMN IS NOT NULL   --checking for RI policies
--AND CONVERT(int, ZSE5.E5TAQV) = 2676504
--AND MEPORF = 'P011673/001A'
--AND ZSE2.E2CVSQ = 002
--AND ZSE2.E2SDSQ = 001
--ORDER BY ZSE3.E3E3A1

--AND ZSE2.E2SXCD <> '*BK'

/*
AND CAST(ZSE5.E5MINB AS VARCHAR(9)) + /*CAST(ZSE3.E3AMCD AS VARCHAR(3))*/ + CAST(tt.transaction_type_mapping_key AS VARCHAR(6)) + cast(ZSE3.E3E0CD AS varchar(9)) 
						 + cast(ZSE3.E3E2CD AS varchar(3)) + cast(ZSE3.E3E3CD AS varchar(3)) + cast(ZSE3.E3E6CD AS varchar(3))
						 + CAST(ZSE3.E3SPPN AS VARCHAR(8)) 
						 
						 = '2681727165355813117XLRE0001'
*/

--and ZSE3.E3E0CD = 355448
/*and E3E0CD = 218193				
AND E3E2CD =	1	
and E3E3CD = 1	
and E3E6CD = 1	
and E3GPMT = 2
*/
--AND ZSE5.E5GRII = 1 --gross figures when this is 0 these are the breakouts of the ceded portion of the premium of the E5GRII = 0 figure.

--and ZSE5.E5MINB = 2169984

/*
AND CAST(ZSE5.E5MINB AS VARCHAR(9)) + CAST(ZSE3.E3AMCD AS VARCHAR(3)) + cast(ZSE3.E3E0CD AS varchar(9)) 
						 + cast(ZSE3.E3E2CD AS varchar(3)) + cast(ZSE3.E3E3CD AS varchar(3)) + cast(ZSE3.E3E6CD AS varchar(3))
						 + CAST(ZSE3.E3SPPN AS VARCHAR(8))
= '391051CED46609116XLRE0001'
*/

--AND ZSE5.E5TAQV = 1276

--/// end of testing

GROUP BY 
ZSE3.E3E0CD, 
ZSE3.E3E6CD, 
ZSE2.E2MANU, 
ZSE2.E2MASE, 
ZSE2.E2RKRS, 
ZSE2.E2SDSQ, 
ZSE2.E2SFEN, 
ZSE2.E2CVSQ, 
ZSE2.E2MAEO, 
ZSE2.E2CVEN, 
ZSE5.E5TRRF, 
ZSE5.E5RXST, 
ZSE5.E5GRII, 
ZSE5.E5E0F8, 
ZSE3.E3AMCD, 
ICRUREP.IAPRFG, 
ICRUREP.IADOSQ, 
ZSE3.E3SPPN, 
ZSE3.E3SPSP, 
ZUSP.SPSPSL, 
ZUSP.SPSPES,
ZSE3.E3E3A1, 
ZSE3.E3E3A2, 
--ZSE3.E3E4CD, 
ZSE4.E4RIMN, 
ZSE4.E4RIMS, 
ZSE4.E4RISS, 
ZSE4.E4RIFC, 
ZSE4.E4SSRI, 
ZSE5.E5FGTD, 
ZSE5.E5DJD1, 
ZSE0.E0DJQ1, 
ZSE5.E5SQTX, 
ZSE0.E0FCRP, 
ZSE5.E5TARN, 
CONVERT(int, ZSE5.E5TAQV), 
ZSE1.E1E1D1, 
ZSE1.E1E1D2, 
ZSE5.E5SQTX, 
ZSE5.E5MINB, 
ZSE5.E5M1CD, 
ZSE5.E5G0PY, 
ZSE3.E3E2CD, 
ZSE3.E3E3CD, 
ZSE0.E0E0N1, 
ZSE5.E5BRNC
,ZSE5.E5CNCD,
ZSE5.E5N1CD,
-- accounts measures
ZSE5.E5PGTX,
ZSE5.E5TARC,
--ZSE5.E5TARA, 
ZSE5.E5TARH, 
ZSE5.E5TARE, 
ZSE5.E5TARI, 
E0CNCD, 
ZSE2.E2SXCD, 
ZSE2.E2C2CD, 
ZHC2.C2C2DS,
tt.transaction_type_mapping_key
							
-- for testing
,zume.meporf
-- end of testing

