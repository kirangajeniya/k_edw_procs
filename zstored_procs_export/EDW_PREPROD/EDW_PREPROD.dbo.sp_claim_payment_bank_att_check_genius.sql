-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: sp_claim_payment_bank_att_check_genius

CREATE  PROCEDURE [dbo].[sp_claim_payment_bank_att_check_genius]
AS

/*****************************************************************************
**		Name:	dbo.sp_claim_payment_bank_info_premium_singapore
**
**		Date:		Author:			Description:
**		----------	------------	---------------------------------------
**		2/18/2025	      			Initial version

**********************************************************************************/
 
	SET NOCOUNT ON
	SET ANSI_WARNINGS OFF 

	  DECLARE @Loadtime datetime
	    set @Loadtime = GETDATE()
       
		-- create details of the processing batch
		DROP TABLE IF EXISTS #ProcessingBatch

		declare @message varchar(50)

		SELECT ProcessingBatchID = NEXT VALUE FOR dbo.DQ_ProcessingBatchSeq -- Need to change to dbo .DQ_
			,BatchDate = GETDATE()
		INTO #ProcessingBatch

		SELECT @Message = CONCAT('Created Processing Batch: ', ProcessingBatchID)
		FROM #ProcessingBatch
/*
		EXEC dbo.DQ_LogProgress @JobID, @ParentJobProgressLogID, 'Transform Payment', @Message, @JobProgressLogID OUTPUT

*/		
	
-- Genius Payment BEGINS
 Delete from [EDW_PREPROD].dbo.DQ_GeniusPayment
		INSERT  INTO [EDW_PREPROD].dbo.DQ_GeniusPayment
                (-- LandID,
				  Branch ,
                  EDWBranch ,
                  Policy_Number ,
                  Claim_Number ,
		  DateOfLoss,
                  Carrier ,
                  Insured ,
                  Movement_Type ,
                  Payment_Type ,
                  Payment_Currency ,
                  Payment_Amount ,
                  PayeeCode ,
                  Payee ,
		  PayeeLegalName ,
		  PayeeLegalName2 ,
                  Account_Number ,
                  ABA_Number ,
                  Swift_Code ,
                  Vetted_By ,
                  Vetted_On ,
                  [Address] ,
                  Email_Notification ,
                  Account_Contact ,
                  Contact_Phone ,
                  Entered_By ,
                  Entered_On ,
                  Authorized_On ,
                  Further_Credit ,
                  Transaction_Date ,
                  Authorized_By ,
                  Their_Reference ,
                  Broker ,
                  AccountCode ,
                  AccountName ,
                  AuditNumber,
		  Claim_Trans_Description,
                  claim_surrogate_number,
		  Claim_Section,
		  Claim_Mvmt_Type_2,
		  CLM_CD,
		  SEC_CD,
		  CLM_TRN_HDR_CD,
		  CLM_TRN_AMT_CD,
	          Claims_Title_Extension,
		  Cause_of_Loss,
	           BRKR_CD
                )		
			

 
				
		SELECT  Branch = mstr.MAMABN ,
                        EDWBranch = edwb.[BranchName] ,
                        Policy_Number = LTRIM(RTRIM(mstr.MAPORF)) COLLATE Latin1_General_CI_AI ,
                        Claim_Number = LTRIM(RTRIM(clmTrnhdr.G0G0OR)) COLLATE Latin1_General_CI_AI ,
                        DateOfLoss = EDW_Staging.dbo.udfOconv(FAFADL) COLLATE Latin1_General_CI_AI ,
                        Carrier = LTRIM(RTRIM(MACNCD)) COLLATE Latin1_General_CI_AI ,
                        Insured = nmsInsrd.NANANM ,
                        Movement_Type = 'CLM' ,
                        Payment_Type = pmt.RATAKB ,
                        Payment_Currency = pmt.RATANE ,
                       -- Payment_Amount = ( pmt.RATAKA * -1 ) ,
						Payment_Amount = ( ZKG3.G3F8TO * -1 ) , --get amount by the movement type
                        PayeeCode = pmt.RAG0PY COLLATE Latin1_General_CI_AI ,
                        Payee = pmt.RATAOM ,
                        PayeeLegalName = COALESCE(znnc.NCLHNM,znnp.NPNPN1,'UNKNOWN') ,
                        PayeeLegalName2 = COALESCE(znnc.NCLHN2,znnp.NPNPN2,'UNKNOWN') ,
                        Account_Number = SUBSTRING(narr3.NRNRNR, 9, 67) ,
                        ABA_Number = SUBSTRING(narr4.NRNRNR, 5, 71) ,
                        Swift_Code = SUBSTRING(narr5.NRNRNR, 7, 69) ,
                        Vetted_By = SUBSTRING(narr6.NRNRNR, 10, 66) ,
                        Vetted_On = CASE WHEN LTRIM(RTRIM(SUBSTRING(narr7.NRNRNR,
                                                              10, 66))) COLLATE Latin1_General_CI_AI = ''
                                         THEN CONVERT(DATETIME,NULL) 
						--WHEN LTRIM(RTRIM(SUBSTRING(narr7.NRNRNR, 10, 66))) = '' THEN NULL 
                                         ELSE 
										 EDW_Staging.dbo.udfOconv(
										 CONVERT(DECIMAL,LTRIM(RTRIM(SUBSTRING(narr7.NRNRNR,
                                                              10, 66))) COLLATE Latin1_General_CI_AI )
															  )
                                    END ,
                        Address = COALESCE(NULLIF(TRIM(CONCAT(aadd.ADADL1, ', ' + aadd.ADADL2, ', ' + aadd.ADADL3, ', ' + aadd.ADADL4, ', ' + aadd.ADADL5)), ''), SUBSTRING(narr8.NRNRNR, 9, 67)),
                        Email_Notification = COALESCE(NULLIF(CASE WHEN SUBSTRING(narr9.NRNRNR, 10, 66) LIKE '%@%' THEN SUBSTRING(narr9.NRNRNR, 10, 66) END, ''), em.PayeeEmail, '') ,
                        Account_Contact = SUBSTRING(narr10.NRNRNR, 9, 67) ,
                        Contact_Phone = SUBSTRING(narr11.NRNRNR, 7, 69) ,
                        Entered_By = SUBSTRING(narr12.NRNRNR, 11, 65) ,
                        Entered_On = EDW_Staging.dbo.udfOconv(SUBSTRING(narr13.NRNRNR,
                                                              11, 65)) ,
                        Authorized_On = EDW_Staging.dbo.udfOconv(pmtAuth.T7DJD1) ,
                        Further_Credit = SUBSTRING(narr14.NRNRNR, 10, 66) ,
                        Transaction_Date = EDW_Staging.dbo.udfOconv(pmt.RAG0PD) ,
                        Authorized_By = authUsr.T8T8UN ,
                        Their_Reference = clmTrnhdr.G0G0TR ,
                        Broker = nmsBrk.NANANM ,
                        zabl.BLMHCD AccountCode ,
                        zabl.BLS1TX AccountName ,
                        CONVERT(VARCHAR(20), E5TAQV) COLLATE Latin1_General_CI_AI AuditNumber,
						clmTrnhdr.G0G0TD COLLATE Latin1_General_CI_AI as claim_trans_description,
						pmt.RATAJA as claim_surrogate_number,
						Claim_Section = FBFBTL,
						Claim_Mvmt_Type_2 =  ZKG3.G3G3M2,
						--stsPost.E5TAQV as audit_number,
						--pmt.RATAJA as claim_surrogate_number1,
						CAST(clmTrnhdr.G0FANO AS VARCHAR(40))  AS CLM_CD,
	                    CAST(clmTrnhdr.G0FANO AS VARCHAR(40)) + CAST(clmTrnhdr.G0FBCD  AS VARCHAR(40)) AS SEC_CD,
	                    CAST(clmTrnhdr.G0F3CD  AS VARCHAR(40)) AS CLM_TRN_HDR_CD,
	                    CAST(ISNULL(ZKG3.G3F8CD, '0') AS VARCHAR(40)) AS CLM_TRN_AMT_CD,
	          CASE 
                   WHEN CHARINDEX('|', REVERSE(Trim(nar.NRNRNR))) > 0 
                THEN RIGHT(Trim(nar.NRNRNR), CHARINDEX('|', REVERSE(Trim(nar.NRNRNR))) - 1)
                  ELSE Trim(nar.NRNRNR)
                       END 
                          AS Claims_Title_Extension ,       
                          ls1.fqfqds AS Cause_of_Loss,
	                  nmsBrk.NANACD AS BRKR_CD
                FROM    SRC_GENIUS_DB.dbo.ZARADF00 pmt --Payment Request
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master mstr ON --Master
                          pmt.RAMANU = mstr.MAMANU
                                                              AND pmt.RAMASE = mstr.MAMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name nmsInsrd ON --Name (Insured)
      mstr.MAPNSN = nmsInsrd.NANACD
                        INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name nmsBrk ON --Name (Broker)
      mstr.MABRNC = nmsBrk.NANACD
                        -- payee legal name
						LEFT OUTER JOIN (SELECT NCNACD,NCEDSQ,NCLHNM,NCLHN2
 FROM (
 SELECT NCNACD,NCEDSQ,NCLHNM,NCLHN2,
 DENSE_RANK() OVER (
 PARTITION BY NCNACD
 ORDER BY NCEDSQ DESC
 ) AS rnk
 FROM SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
 ) ranked_znnc
 WHERE rnk = 1
) znnc
	ON znnc.NCNACD = pmt.RAG0PY  
                                                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNPDF00_PersonDetail  znnp ON znnp.NPNACD = pmt.RAG0PY
                        INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader clmTrnhdr ON --Claim Transaction Header
      pmt.RAFANO = clmTrnhdr.G0FANO
                                                              AND pmt.RAFBCD = clmTrnhdr.G0FBCD
                                                              AND pmt.RAF3CD = clmTrnhdr.G0F3CD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa ON zkfa.FAFANO = pmt.RAFANO
	                LEFT OUTER JOIN SRC_GENIUS_DB.[dbo].[ZKFQDF00_LossAnalysis1]  ls1 on zkfa.FAFA1L = ls1.fqfqcd
						/*  changes for Claim Section*/	
	LEFT OUTER JOIN (SELECT clmst.fafang,FAFANO,nrnrgu, narr.nrnrnr,rnk 
 from SRC_GENIUS_DB.[dbo].[ZKFADF00_ClaimMaster] clmst inner join (
 SELECT nrnrgu,nrnrnr,
 DENSE_RANK() OVER (
 PARTITION BY nrnrgu
 ORDER BY nrnrsq DESC
 ) AS rnk
 FROM SRC_GENIUS_DB.[dbo].[ZNNRDF00_NarrativeLine]narr --where narr.nrnrgu='3855039'
 ) narr on clmst.fafang = narr.nrnrgu
 WHERE rnk = 1 ) as NAR ON NAR.FAFANO = pmt.RAFANO	
						LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
							ON clmTrnhdr.G0FANO = ZKFB.FBFANO
							AND clmTrnhdr.G0FBCD = ZKFB.FBFBCD
						/*Changes for Movement Type */
						INNER JOIN SRC_GENIUS_DB.dbo.[ZKG3DF00_ClaimTransAmount] zkg3
							ON zkg3.G3FANO = pmt.RAFANO 
							and zkg3.G3FBCD = pmt.RAFBCD 
							and zkg3.G3F3CD = pmt.RAF3CD 
							AND ZKG3.G3G3PO='1'
						/*End Claim Section and Movement Type*/
	                  INNER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting stsPost ON -- Statistics Postings
      pmt.RATAJA = stsPost.E5TAJA
                                                              AND pmt.RATAJB = stsPost.E5TAJB
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZABLDF00_AccountMaster zabl ON zabl.BLMPNB = E5MPNB -- account master
                                                              AND BLCNCD = MACNCD
                        INNER JOIN SRC_GENIUS_DB.dbo.ZKT7DF00_ClaimAuthEntries pmtAuth ON -- Payment Autorization
      pmt.RATAJA = pmtAuth.T7TAJA
                                                              AND pmt.RATAJB = pmtAuth.T7TAJB
                                                              AND pmt.RAFANO = pmtAuth.T7FANO
                                                              AND pmt.RAFBCD = pmtAuth.T7FBCD
                                                              AND pmt.RAF3CD = pmtAuth.T7F3CD
                        INNER JOIN SRC_GENIUS_DB.dbo.ZKT8DF00_User authUsr ON -- Autorization User Name
      pmtAuth.T7T8ID = authUsr.T8T8ID
                        LEFT OUTER JOIN EDW_Staging.dbo._USBranchMappings edwb ON -- EDW branch mappings
      edwb.Branch = MAMABN
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr3 ON clmTrnhdr.G0F3NG = narr3.NRNRGU
                                                              AND narr3.NRNRSQ = 3
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr4 ON clmTrnhdr.G0F3NG = narr4.NRNRGU
                                                              AND narr4.NRNRSQ = 4
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr5 ON clmTrnhdr.G0F3NG = narr5.NRNRGU
                                                              AND narr5.NRNRSQ = 5
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr6 ON clmTrnhdr.G0F3NG = narr6.NRNRGU
                                                              AND narr6.NRNRSQ = 6
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr7 ON clmTrnhdr.G0F3NG = narr7.NRNRGU
                                                              AND narr7.NRNRSQ = 7
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr8 ON clmTrnhdr.G0F3NG = narr8.NRNRGU
                                                              AND narr8.NRNRSQ = 8
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr9 ON clmTrnhdr.G0F3NG = narr9.NRNRGU
                                                              AND narr9.NRNRSQ = 9
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr10 ON clmTrnhdr.G0F3NG = narr10.NRNRGU
                                                              AND narr10.NRNRSQ = 10
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr11 ON clmTrnhdr.G0F3NG = narr11.NRNRGU
                                                              AND narr11.NRNRSQ = 11
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr12 ON clmTrnhdr.G0F3NG = narr12.NRNRGU
                                                              AND narr12.NRNRSQ = 12
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr13 ON clmTrnhdr.G0F3NG = narr13.NRNRGU
                                                              AND narr13.NRNRSQ = 13
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr14 ON clmTrnhdr.G0F3NG = narr14.NRNRGU
                                                              AND narr14.NRNRSQ = 14
						LEFT JOIN (
							SELECT AddressesForName = COUNT(0) OVER (PARTITION BY nta.NZNACD)
								,NZNACD = nta.NZNACD
								,ADADL1 = NULLIF(TRIM(pa.ADADL1), '')
								,ADADL2 = NULLIF(TRIM(pa.ADADL2), '')
								,ADADL3 = NULLIF(TRIM(pa.ADADL3), '')
								,ADADL4 = NULLIF(TRIM(pa.ADADL4), '')
								,ADADL5 = NULLIF(TRIM(pa.ADADL5), '')
							FROM SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress nta
							LEFT JOIN SRC_GENIUS_DB.dbo.ZNADDF00_PostalAddress pa
								ON pa.ADADCD = nta.NZADCD
							) aadd
							ON aadd.NZNACD = pmt.RAG0PY
							AND (aadd.AddressesForName = 1
								OR SUBSTRING(narr8.NRNRNR, 9, 67) LIKE aadd.ADADL1 + '%')
						LEFT JOIN (
							SELECT znn8.N8NACD
								,PayeeEmail = SUBSTRING(znnr.NRNRNR, 7, 100)
							FROM (
								SELECT znn8.N8NACD
									,znn8.N8NRGU
									,MostRecent = ROW_NUMBER() OVER (PARTITION BY znn8.N8NACD ORDER BY znn8.N8AT01 DESC)
								FROM SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails znn8
								WHERE znn8.N8NUCD = 'END'
								) znn8
							INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr
								ON znnr.NRNRGU = N8NRGU
							WHERE znn8.MostRecent = 1
								AND znnr.NRNRSQ = 1
								AND znnr.NRNRNR LIKE 'Email|%[A-Z]%@%[A-Z]%.%[A-Z]%'
							) em
							ON em.N8NACD = znnc.NCNACD
                WHERE   pmt.RATAJC = '1'
                       -- AND                                       --1 = 'Authorized Payments'
                   --  AND   LTRIM(RTRIM(pmt.RATAKB)) <> 'ACE' -- only include drafts and wires
	                AND cast (EDW_Staging.dbo.udfOconv(pmt.RAG0PD) as datetime) >= '2023-11-01 00:00:00.000'
                        --AND stsPost.E5TARI = '1'
                       -- AND                                 --non Allocated Payments (not processed)
                      --  MACNCD NOT IN ('AWRE', 'AWACUS' )    -- non-US (removed this filter 2018-05-03) - For new automated Genius Payments process US carriers AWAC and NUIC are required
              -- option (force order)

			 
				
-- Genius Payment ENDS

-- get all payments from the load.GeniusPayment table and determine exclusions
	 DROP TABLE IF EXISTS #AllPayment
		
SELECT PaymentID = NEXT VALUE FOR dbo.DQ_PaymentSeq 
			,Branch  = LTRIM(RTRIM(p.Branch)) COLLATE Latin1_General_BIN
			,EDWBranch = LTRIM(RTRIM(p.EDWBranch)) COLLATE Latin1_General_BIN
			,Policy_Number = LTRIM(RTRIM(p.Policy_Number)) COLLATE Latin1_General_BIN
			,Claim_Number = LTRIM(RTRIM(p.Claim_Number)) COLLATE Latin1_General_BIN
			,DateOfLoss = p.DateOfLoss
			,Carrier = LTRIM(RTRIM(p.Carrier)) COLLATE Latin1_General_BIN
			,Insured = LTRIM(RTRIM(p.Insured)) COLLATE Latin1_General_BIN
			,Movement_Type = LTRIM(RTRIM(p.Movement_Type)) COLLATE Latin1_General_BIN
			,Payment_Type = LTRIM(RTRIM(p.Payment_Type)) COLLATE Latin1_General_BIN
			,Payment_Currency = LTRIM(RTRIM(p.Payment_Currency)) COLLATE Latin1_General_BIN
			,Payment_Amount = p.Payment_Amount
			,PayeeCode = LTRIM(RTRIM(p.PayeeCode)) COLLATE Latin1_General_BIN
			,Payee = LTRIM(RTRIM(p.Payee)) COLLATE Latin1_General_BIN
			,PayeeLegalName = LTRIM(RTRIM(p.PayeeLegalName)) COLLATE Latin1_General_BIN
			,PayeeLegalName2 = LTRIM(RTRIM(p.PayeeLegalName2)) COLLATE Latin1_General_BIN
			,Account_Number = LTRIM(RTRIM(p.Account_Number)) COLLATE Latin1_General_BIN
			,ABA_Number = LTRIM(RTRIM(p.ABA_Number)) COLLATE Latin1_General_BIN
			,Swift_Code = LTRIM(RTRIM(p.Swift_Code)) COLLATE Latin1_General_BIN
			,Vetted_By = LTRIM(RTRIM(p.Vetted_By)) COLLATE Latin1_General_BIN
			,Vetted_On = p.Vetted_On
			,Address = LTRIM(RTRIM(p.Address)) COLLATE Latin1_General_BIN
			,Email_Notification = LTRIM(RTRIM(p.Email_Notification)) COLLATE Latin1_General_BIN
			,Account_Contact = LTRIM(RTRIM(p.Account_Contact)) COLLATE Latin1_General_BIN
			,Contact_Phone = LTRIM(RTRIM(p.Contact_Phone)) COLLATE Latin1_General_BIN
			,Entered_By = LTRIM(RTRIM(p.Entered_By)) COLLATE Latin1_General_BIN
			,Entered_On = p.Entered_On
			,Authorized_On = p.Authorized_On
			,Further_Credit = LTRIM(RTRIM(p.Further_Credit)) COLLATE Latin1_General_BIN
			,Transaction_Date = p.Transaction_Date
			,Authorized_By = LTRIM(RTRIM(p.Authorized_By)) COLLATE Latin1_General_BIN
			,Their_Reference = LTRIM(RTRIM(p.Their_Reference)) COLLATE Latin1_General_BIN
			,Broker = LTRIM(RTRIM(p.Broker)) COLLATE Latin1_General_BIN
			,AccountCode = LTRIM(RTRIM(p.AccountCode)) COLLATE Latin1_General_BIN
			,AccountName = LTRIM(RTRIM(p.AccountName)) COLLATE Latin1_General_BIN
			,AuditNumber = LTRIM(RTRIM(p.AuditNumber)) COLLATE Latin1_General_BIN
			,Claim_Trans_Description = LTRIM(RTRIM(p.Claim_Trans_Description)) COLLATE Latin1_General_BIN
			,Claim_Surrogate_Number = p.Claim_Surrogate_Number
			,Claim_Mvmt_Type_2 = LTRIM(RTRIM(p.Claim_Mvmt_Type_2)) COLLATE Latin1_General_BIN
			,Claim_Section = LTRIM(RTRIM(p.Claim_Section)) COLLATE Latin1_General_BIN
			,ExcludeReason = CASE WHEN e.ExclusionReason IS NOT NULL THEN e.ExclusionReason
				WHEN p.Payment_Amount <= 0 THEN 'Payment Amount must be greater than zero'
				WHEN pp.AuditNumber IS NOT NULL THEN 'Based on the AuditNumber, this payment has been processed before'
				END
			,CLM_CD
		    ,SEC_CD
			,CLM_TRN_HDR_CD
			,CLM_TRN_AMT_CD
	                ,Claims_Title_Extension
		    ,Cause_of_Loss
	            ,BRKR_CD
			INTO #AllPayment
		-- FROM land.GeniusPayment p
		FROM [EDW_PREPROD].dbo.DQ_GeniusPayment p
		OUTER APPLY ( 
			SELECT x.ExclusionReason
			FROM (
				SELECT ep.ExclusionReason
					,ApplicationPriority = ROW_NUMBER() OVER (PARTITION BY p.LandID ORDER BY CASE WHEN ep.PaymentType IS NOT NULL THEN 8 ELSE 0 END
						+ CASE WHEN ep.AuditNumber IS NOT NULL THEN 4 ELSE 0 END
						+ CASE WHEN ep.Carrier IS NOT NULL THEN 2 ELSE 0 END
						+ CASE WHEN ep.Branch IS NOT NULL THEN 1 ELSE 0 END DESC)
				FROM DBO.DQ_ExcludePayment ep
				WHERE COALESCE(ep.PaymentType, p.Payment_Type) = p.Payment_Type
					AND COALESCE(ep.Carrier, p.Carrier) = p.Carrier
					AND COALESCE(ep.Branch, p.Branch) = p.Branch
					AND COALESCE(ep.AuditNumber, p.AuditNumber) = p.AuditNumber
				) x
			WHERE x.ApplicationPriority = 1
			) e
		LEFT JOIN (
			SELECT DISTINCT pp.AuditNumber
			-- FROM payment.ProcessedPayment pp
			FROM EDW_PREPROD.dbo.bank_att_check_processed_genius pp
		) pp
			ON pp.AuditNumber = p.AuditNumber  ------ isnull
			

--		SET @Message = CONCAT('Loaded ', @@ROWCOUNT, ' payments from landing table')

--		EXEC dbo.DQ_LogProgress @JobID, @ParentJobProgressLogID, 'Transform Payment', @Message, @JobProgressLogID OUTPUT

		-- get all non-excluded payments for processing
		DROP TABLE IF EXISTS #GeniusPayment

		SELECT PaymentID = ap.PaymentID 
			,Branch = ap.Branch COLLATE Latin1_General_BIN
			,EDWBranch = ap.EDWBranch COLLATE Latin1_General_BIN
			,Policy_Number = ap.Policy_Number COLLATE Latin1_General_BIN
			,Claim_Number = ap.Claim_Number COLLATE Latin1_General_BIN
			,DateOfLoss = ap.DateOfLoss
			,Carrier = ap.Carrier COLLATE Latin1_General_BIN
			,Insured = ap.Insured COLLATE Latin1_General_BIN
			,Movement_Type = ap.Movement_Type COLLATE Latin1_General_BIN
			,Payment_Type = ap.Payment_Type COLLATE Latin1_General_BIN
			,Payment_Currency = COALESCE(cm.MapToCurrencyCode COLLATE DATABASE_DEFAULT, ap.Payment_Currency COLLATE DATABASE_DEFAULT) COLLATE DATABASE_DEFAULT
			,Original_Payment_Currency = ap.Payment_Currency COLLATE Latin1_General_BIN
			,Payment_Amount = ap.Payment_Amount
			,PayeeCode = ap.PayeeCode COLLATE Latin1_General_BIN
			,Payee = ap.Payee COLLATE Latin1_General_BIN
			,PayeeLegalName = ap.PayeeLegalName COLLATE Latin1_General_BIN
			,PayeeLegalName2 = ap.PayeeLegalName2 COLLATE Latin1_General_BIN
			,Account_Number = ap.Account_Number COLLATE Latin1_General_BIN
			,ABA_Number = ap.ABA_Number COLLATE Latin1_General_BIN
			,Swift_Code = ap.Swift_Code COLLATE Latin1_General_BIN
			,Vetted_By = ap.Vetted_By COLLATE Latin1_General_BIN
			,Vetted_On = ap.Vetted_On
			,Address = ap.Address COLLATE Latin1_General_BIN
			,Email_Notification = ap.Email_Notification COLLATE Latin1_General_BIN
			,Account_Contact = ap.Account_Contact COLLATE Latin1_General_BIN
			,Contact_Phone = ap.Contact_Phone COLLATE Latin1_General_BIN
			,Entered_By = ap.Entered_By COLLATE Latin1_General_BIN
			,Entered_On = ap.Entered_On
			,Authorized_On = ap.Authorized_On
			,Further_Credit = ap.Further_Credit COLLATE Latin1_General_BIN
			,Transaction_Date = ap.Transaction_Date
			,Authorized_By = ap.Authorized_By COLLATE Latin1_General_BIN
			,Their_Reference = ap.Their_Reference COLLATE Latin1_General_BIN
			,Broker = ap.Broker COLLATE Latin1_General_BIN
			,AccountCode = ap.AccountCode COLLATE Latin1_General_BIN
			,AccountName = ap.AccountName COLLATE Latin1_General_BIN
			,AuditNumber = ap.AuditNumber COLLATE Latin1_General_BIN
			,Claim_Trans_Description = ap.Claim_Trans_Description COLLATE Latin1_General_BIN
			,Claim_Surrogate_Number = ap.Claim_Surrogate_Number
			,Claim_Mvmt_Type_2 = ap.Claim_Mvmt_Type_2 COLLATE Latin1_General_BIN
			,Claim_Section = ap.Claim_Section COLLATE Latin1_General_BIN
			,ap.CLM_CD
		    ,ap.SEC_CD
			,ap.CLM_TRN_HDR_CD
			,ap.CLM_TRN_AMT_CD
	        ,ap.Claims_Title_Extension
			,ap.Cause_of_Loss
	       ,ap.BRKR_CD
	      ,ap.ExcludeReason
		 INTO #GeniusPayment
		FROM #AllPayment ap  
		LEFT JOIN dbo.DQ_CurrencyMap cm
			ON cm.CurrencyCode  COLLATE DATABASE_DEFAULT  = ap.Payment_Currency  COLLATE DATABASE_DEFAULT
		  --WHERE ap.ExcludeReason!='Based on the AuditNumber, this payment has been processed before'


--		SET @Message = CONCAT('Prepared ', @@ROWCOUNT, ' payments for processing')

--		EXEC dbo.DQ_LogProgress @JobID, @ParentJobProgressLogID, 'Transform Payment', @Message, @JobProgressLogID OUTPUT

--		EXEC dbo.DQ_LogProgress @JobID, @ParentJobProgressLogID, 'Transform Payment', 'Mapping payments to business units', @JobProgressLogID OUTPUT


	---Loaded Data into DQ_SifOif  	
		 	
		SELECT 
		DISTINCT 
		ClaimNumber = gp.Claim_Number
	,SifOif = CAST(CASE WHEN ap.SIF_OIF in ('SIF', 'OIF') THEN ap.SIF_OIF ELSE 'N/A' END AS VARCHAR(5))  into #temp_SifOif 
FROM (
	SELECT 
	--DISTINCT
	gp.Claim_Number
	--FROM EDW_PREPROD.dbo.LOOKUP_GNS_PAYMENT_LEDGER gp
	FROM [EDW_PREPROD].dbo.DQ_GeniusPayment gp
	) gp
INNER JOIN (
	SELECT
	--DISTINCT
	mc.CLM_MSTR_REF
		,mc.MSTR_PLCY_PARENT
	FROM dbo.MAP_CLM_EDW mc
	) mc
	ON mc.CLM_MSTR_REF = gp.Claim_Number
INNER JOIN dbo.MAP_POLICY_DIRECT mpd
	on mpd.BE_ID = mc.MSTR_PLCY_PARENT
INNER JOIN dbo.ATT_PLCY_EDW ap
	on ap.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD

	insert into EDW_PREPROD.dbo.DQ_SifOif 
		(
		ClaimNumber,
	        SifOif
		)
		select t.ClaimNumber,t.SifOif from #temp_SifOif  t 
		left join dbo.DQ_SifOif SIF on sif.ClaimNumber = t.ClaimNumber 
		where sif.ClaimNumber is null

		-- map each payment to a business unit (it should map to one and one only.
		-- If this fails because there was no mapping in the static.OwnBankMap table then a mapping needs to be added (less likely) or the Carrier/Branch combination needs to be excluded in the static.ExcludePayment table (more likely).
		-- If this fails because there are duplicates, then the mappings in the static.OwnBankMap table should be review to ensure that only those mappings that should be active are active.
				
		
		DROP TABLE IF EXISTS #PaymentBusinessUnitMap

		CREATE TABLE #PaymentBusinessUnitMap
		(PaymentID INT NOT NULL
		,BusinessUnit VARCHAR(5) COLLATE Latin1_General_BIN NOT NULL
		,UNIQUE (PaymentID, BusinessUnit)
		)

		INSERT INTO #PaymentBusinessUnitMap
		(PaymentID
		,BusinessUnit
		)
		SELECT DISTINCT gp.PaymentID
			,obm.BusinessUnit
		FROM #GeniusPayment gp
		-- LEFT JOIN land.SifOif so
		LEFT JOIN dbo.DQ_SifOif so
			ON so.ClaimNumber COLLATE DATABASE_DEFAULT= gp.Claim_Number  COLLATE DATABASE_DEFAULT 
		LEFT JOIN dbo.DQ_OwnBankMap obm
			ON COALESCE(obm.Fund , so.SifOif ) = so.SifOif  
			AND COALESCE(obm.Carrier COLLATE DATABASE_DEFAULT, gp.Carrier COLLATE DATABASE_DEFAULT) = gp.Carrier COLLATE DATABASE_DEFAULT
			AND COALESCE(obm.Branch COLLATE DATABASE_DEFAULT, gp.Branch COLLATE DATABASE_DEFAULT)  = gp.Branch COLLATE DATABASE_DEFAULT
			AND COALESCE(obm.PaymentCurrency COLLATE DATABASE_DEFAULT , gp.Payment_Currency  COLLATE DATABASE_DEFAULT)  = gp.Payment_Currency  
			AND COALESCE(obm.PaymentType COLLATE DATABASE_DEFAULT, gp.Payment_Type COLLATE DATABASE_DEFAULT) = gp.Payment_Type
			AND obm.Active = 1
			where obm.BusinessUnit is not null -- Added additional condition to ignore null records 


--		EXEC dbo.DQ_LogProgress @JobID, @ParentJobProgressLogID, 'Transform Payment', 'Preparing to analyse beneficiary bank details', @JobProgressLogID OUTPUT

		-- gather the beneficiary bank account information from each payment and calculate a unique set of them.  It is more efficient
		-- to process the beneficiary bank account information per unique combination than for each payment as it is often the case that
		-- there will be multiple payments pending for each payee.
		DROP TABLE IF EXISTS #PaymentBeneficiaryBase

		SELECT gp.PaymentID
			,BeneficiaryBankDetailID = DENSE_RANK() OVER (ORDER BY gp.Payment_Currency, gp.PayeeCode, gp.Account_Number, gp.ABA_Number, gp.Swift_Code, pbum.BusinessUnit)
			,BeneficiaryBankDetailInstance = DENSE_RANK() OVER (PARTITION BY gp.Payment_Currency, gp.PayeeCode, gp.Account_Number, gp.ABA_Number, gp.Swift_Code, pbum.BusinessUnit ORDER BY gp.PaymentID)
			,PaymentCurrency = gp.Payment_Currency COLLATE Latin1_General_BIN
			,PayeeCode = gp.PayeeCode COLLATE Latin1_General_BIN
			,AccountNumber = gp.Account_Number COLLATE Latin1_General_BIN
			,ABANumber = gp.ABA_Number COLLATE Latin1_General_BIN
			,SwiftCode = gp.Swift_Code COLLATE Latin1_General_BIN
			,BusinessUnit = pbum.BusinessUnit COLLATE Latin1_General_BIN
		INTO #PaymentBeneficiaryBase
		FROM #GeniusPayment gp
		INNER JOIN #PaymentBusinessUnitMap pbum
			ON pbum.PaymentID = gp.PaymentID
		WHERE NOT (NULLIF(gp.Account_Number, '') IS NULL AND NULLIF(gp.ABA_Number, '') IS NULL AND NULLIF(gp.Swift_Code, '') IS NULL)

		-- pivot the AccountNumber, ABANumber and SwiftCode fields for easier processing ie. trying to work out what has been entered in each of the fields as
		-- the users are forced to put all necessary bank account information in these 3 fields and there is no standard way of doing that.
		-- Note that in queries below, additional entries can be added to this table when fields are split, the SplitIdentifier field allows identification of where
		-- the split fields have come from and allow the original field to be excluded from further examination once it has been split
		DROP TABLE IF EXISTS #BeneficiaryBankComponent

		CREATE TABLE #BeneficiaryBankComponent
		(ComponentID INT IDENTITY NOT NULL
		,SplitFromComponentID INT NULL
		,BeneficiaryBankDetailID INT NOT NULL
		,PaymentCurrency VARCHAR(3) COLLATE Latin1_General_BIN NOT NULL
		,BusinessUnit VARCHAR(5) COLLATE Latin1_General_BIN NOT NULL
		,SourceField VARCHAR(4) COLLATE Latin1_General_BIN NOT NULL
		,SplitIdentifier VARCHAR(20) COLLATE Latin1_General_BIN NULL
		,FieldValue VARCHAR(100) COLLATE Latin1_General_BIN NOT NULL
		,SpaceFreeFieldValue VARCHAR(100) COLLATE Latin1_General_BIN NOT NULL
		,FullyCleanedFieldValue VARCHAR(100) COLLATE Latin1_General_BIN NOT NULL
		,PRIMARY KEY (ComponentID)
		)

		INSERT INTO #BeneficiaryBankComponent
		(BeneficiaryBankDetailID
		,PaymentCurrency
		,BusinessUnit
		,SourceField
		,FieldValue
		,SpaceFreeFieldValue
		,FullyCleanedFieldValue
		)
		SELECT y.BeneficiaryBankDetailID
			,y.PaymentCurrency
			,y.BusinessUnit
			,y.SourceField
			,y.FieldValue
			,y.SpaceFreeFieldValue
			,y.FullyCleanedFieldValue
		FROM (
			SELECT x.BeneficiaryBankDetailID
				,x.PaymentCurrency
				,x.BusinessUnit
				,x.SourceField
				,x.FieldValue
				,SpaceFreeFieldValue = REPLACE(x.FieldValue, ' ', '')
				,FullyCleanedFieldValue = dbo.RegexReplace(x.FieldValue, '[-; ./\t]', '', 0)
			FROM (
				SELECT BeneficiaryBankDetailID = pbb.BeneficiaryBankDetailID
					,PaymentCurrency = pbb.PaymentCurrency
					,BusinessUnit = pbb.BusinessUnit
					,SourceField = 'ACC'
					,FieldValue = LTRIM(RTRIM(pbb.AccountNumber))
				FROM #PaymentBeneficiaryBase pbb
				WHERE pbb.BeneficiaryBankDetailInstance = 1
					AND NULLIF(pbb.AccountNumber, '') IS NOT NULL
				UNION ALL
				SELECT BeneficiaryBankDetailID = pbb.BeneficiaryBankDetailID
					,PaymentCurrency = pbb.PaymentCurrency
					,BusinessUnit = pbb.BusinessUnit
					,SourceField = 'ABA'
					,FieldValue = LTRIM(RTRIM(pbb.ABANumber))
				FROM #PaymentBeneficiaryBase pbb
				WHERE pbb.BeneficiaryBankDetailInstance = 1
					AND NULLIF(pbb.ABANumber, '') IS NOT NULL
				UNION ALL
				SELECT BeneficiaryBankDetailID = pbb.BeneficiaryBankDetailID
					,PaymentCurrency = pbb.PaymentCurrency
					,BusinessUnit = pbb.BusinessUnit
					,SourceField = 'SWFT'
					,FieldValue = LTRIM(RTRIM(pbb.SwiftCode))
				FROM #PaymentBeneficiaryBase pbb
				WHERE pbb.BeneficiaryBankDetailInstance = 1
					AND NULLIF(pbb.SwiftCode, '') IS NOT NULL
				) x
			) y
		WHERE NULLIF(y.FullyCleanedFieldValue, '') IS NOT NULL

		-- prepare the table that will hold identified beneficiary bank detail components.  Note that the queries below work on the #BeneficiaryBankComponent table
		-- and exclude entries from this table (as they have already been identified).
		DROP TABLE IF EXISTS #IdentifiedBeneficiaryBankComponent

		CREATE TABLE #IdentifiedBeneficiaryBankComponent
		(ComponentID INT NOT NULL
		,BeneficiaryBankDetailID INT NOT NULL
		,ComponentType VARCHAR(15) COLLATE Latin1_General_BIN NOT NULL
		,ComponentValue VARCHAR(100) COLLATE Latin1_General_BIN NOT NULL
		,PRIMARY KEY (ComponentID)
		)

		-- loop through the rules for processing.  Multiple passes are required because the initial rules work on identifying a whole field, 
		-- where as the final rules identify where the fields can be split into multiple fields i.e. where the user enters more than one piece of information in a field
		DECLARE @lProcess BIT = CAST((SELECT COUNT(0) FROM (SELECT TOP 1 ComponentID FROM #BeneficiaryBankComponent) x) AS BIT)
		DECLARE @lPass INT = 0

		WHILE @lProcess = 1
		BEGIN
			SET @lPass = @lPass + 1
--			SET @Message = CONCAT('Analysing beneficiary bank details pass: ', @lPass)

--			EXEC dbo.DQ_LogProgress @JobID, @ParentJobProgressLogID, 'Transform Payment', @Message, @JobProgressLogID OUTPUT

			-- Determine Swift Code
			INSERT INTO #IdentifiedBeneficiaryBankComponent
			(ComponentID
			,BeneficiaryBankDetailID
			,ComponentType
			,ComponentValue
			)
			SELECT bbc.ComponentID
				,bbc.BeneficiaryBankDetailID
				,ComponentType = 'SWIFT'
				,ComponentValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			CROSS JOIN (
				SELECT CountryCodes = dbo.UniqueAgg(c.CountryCode, '|')
				FROM dbo.DQ_Country c
				) c
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, CONCAT('^[A-Z]{4}(?:', c.CountryCodes, ')[0-9A-Z]{2}(?:[0-9A-Z]{3})?$'), 0) x
			WHERE x.MatchGroup = 0

			-- Determine IBAN
			INSERT INTO #IdentifiedBeneficiaryBankComponent
			(ComponentID
			,BeneficiaryBankDetailID
			,ComponentType
			,ComponentValue
			)
			SELECT bbc.ComponentID
				,bbc.BeneficiaryBankDetailID
				,ComponentType = 'IBAN'
				,ComponentValue = bbc.FullyCleanedFieldValue
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			INNER JOIN dbo.DQ_IBANLength il
				on il.CountryCode collate database_default = SUBSTRING(bbc.FullyCleanedFieldValue, 1, 2) collate database_default
				AND il.IBANLength = LEN(bbc.FullyCleanedFieldValue)

			-- Determine Labelled BSB
			INSERT INTO #IdentifiedBeneficiaryBankComponent
			(ComponentID
			,BeneficiaryBankDetailID
			,ComponentType
			,ComponentValue
			)
			SELECT bbc.ComponentID
				,bbc.BeneficiaryBankDetailID
				,ComponentType = 'BSB'
				,ComponentValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^BSB(?:N|No|Number|#)?:?([0-9]{6})$', 0) x
			WHERE x.MatchGroup = 1

			-- Determine Unlabelled BSB
			INSERT INTO #IdentifiedBeneficiaryBankComponent
			(ComponentID
			,BeneficiaryBankDetailID
			,ComponentType
			,ComponentValue
			)
			SELECT bbc.ComponentID
				,bbc.BeneficiaryBankDetailID
				,ComponentType = 'BSB'
				,ComponentValue = bbc.FullyCleanedFieldValue
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			LEFT JOIN (
				SELECT ibbc.BeneficiaryBankDetailID
					,IBAN = MAX(CASE WHEN ibbc.ComponentType = 'IBAN' THEN ibbc.ComponentValue END)
					,Swift = MAX(CASE WHEN ibbc.ComponentType = 'SWIFT' THEN ibbc.ComponentValue END)
					,AccountNumber = MAX(CASE WHEN ibbc.ComponentType = 'ACC' THEN ibbc.ComponentValue END)
					,SortCode = MAX(CASE WHEN ibbc.ComponentType = 'SORT' THEN ibbc.ComponentValue END)
					,ABA = MAX(CASE WHEN ibbc.ComponentType = 'ABA' THEN ibbc.ComponentValue END)
					,BSB = MAX(CASE WHEN ibbc.ComponentType = 'BSB' THEN ibbc.ComponentValue END)
					,IFSC = MAX(CASE WHEN ibbc.ComponentType = 'IFSC' THEN ibbc.ComponentValue END)
					,Bank = MAX(CASE WHEN ibbc.ComponentType = 'BANK' THEN ibbc.ComponentValue END)
					,Branch = MAX(CASE WHEN ibbc.ComponentType = 'BRANCH' THEN ibbc.ComponentValue END)
				FROM #IdentifiedBeneficiaryBankComponent ibbc
				GROUP BY ibbc.BeneficiaryBankDetailID
				) ibbc
				ON ibbc.BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
			WHERE bbc.SourceField != 'ACC'
				AND ibbc.BSB IS NULL
				AND bbc.FullyCleanedFieldValue LIKE '[0-9][0-9][0-9][0-9][0-9][0-9]'
				AND (bbc.BusinessUnit = 'YAU'
					OR SUBSTRING(ibbc.Swift, 5, 2) IN ('AU', 'NZ')
					OR (ibbc.Swift IS NULL
						AND bbc.PaymentCurrency = 'AUD')
					)

			-- Determine Sort Codes
			INSERT INTO #IdentifiedBeneficiaryBankComponent
			(ComponentID
			,BeneficiaryBankDetailID
			,ComponentType
			,ComponentValue
			)
			SELECT bbc.ComponentID
				,bbc.BeneficiaryBankDetailID
				,ComponentType = 'SORT'
				,ComponentValue = bbc.FullyCleanedFieldValue
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			LEFT JOIN (
				SELECT ibbc.BeneficiaryBankDetailID
					,IBAN = MAX(CASE WHEN ibbc.ComponentType = 'IBAN' THEN ibbc.ComponentValue END)
					,Swift = MAX(CASE WHEN ibbc.ComponentType = 'SWIFT' THEN ibbc.ComponentValue END)
					,AccountNumber = MAX(CASE WHEN ibbc.ComponentType = 'ACC' THEN ibbc.ComponentValue END)
					,SortCode = MAX(CASE WHEN ibbc.ComponentType = 'SORT' THEN ibbc.ComponentValue END)
					,ABA = MAX(CASE WHEN ibbc.ComponentType = 'ABA' THEN ibbc.ComponentValue END)
					,BSB = MAX(CASE WHEN ibbc.ComponentType = 'BSB' THEN ibbc.ComponentValue END)
					,IFSC = MAX(CASE WHEN ibbc.ComponentType = 'IFSC' THEN ibbc.ComponentValue END)
					,Bank = MAX(CASE WHEN ibbc.ComponentType = 'BANK' THEN ibbc.ComponentValue END)
					,Branch = MAX(CASE WHEN ibbc.ComponentType = 'BRANCH' THEN ibbc.ComponentValue END)
				FROM #IdentifiedBeneficiaryBankComponent ibbc
				GROUP BY ibbc.BeneficiaryBankDetailID
				) ibbc
				ON ibbc.BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
			WHERE bbc.SourceField != 'ACC'
				AND bbc.FullyCleanedFieldValue LIKE '[0-9][0-9][0-9][0-9][0-9][0-9]'
				AND (bbc.BusinessUnit = 'YEU'
					OR SUBSTRING(ibbc.Swift, 5, 2) = 'GB'
					OR LEFT(ibbc.IBAN, 2) = 'GB'
					)

			-- Determine ABA Routing Numbers with check on Swift
			INSERT INTO #IdentifiedBeneficiaryBankComponent
			(ComponentID
			,BeneficiaryBankDetailID
			,ComponentType
			,ComponentValue
			)
			SELECT bbc.ComponentID
				,bbc.BeneficiaryBankDetailID
				,ComponentType = 'ABA'
				,ComponentValue = bbc.FullyCleanedFieldValue
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			INNER JOIN #IdentifiedBeneficiaryBankComponent ibbc
				ON ibbc.BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				AND ibbc.ComponentType = 'SWIFT'
				AND SUBSTRING(ibbc.ComponentValue, 5, 2) IN ('CA', 'US', 'GU')
			WHERE bbc.SourceField != 'ACC'
				AND bbc.FullyCleanedFieldValue LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'

			-- Determine ABA Routing Numbers with Payment Currency USD and no Swift code
			INSERT INTO #IdentifiedBeneficiaryBankComponent
			(ComponentID
			,BeneficiaryBankDetailID
			,ComponentType
			,ComponentValue
			)
			SELECT bbc.ComponentID
				,bbc.BeneficiaryBankDetailID
				,ComponentType = 'ABA'
				,ComponentValue = bbc.FullyCleanedFieldValue
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
				ON ibbc.BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				AND ibbc.ComponentType = 'SWIFT'
			WHERE bbc.SourceField != 'ACC'
				AND bbc.FullyCleanedFieldValue LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
				AND bbc.PaymentCurrency = 'USD'
				AND ibbc.BeneficiaryBankDetailID IS NULL

			-- Count split fields as if there are split fields the above rules should be looped through again to cover the newly split fields
			DECLARE @SplitCount INT = 0

			-- Split HK Bank Account to remove first 3 digits if the account number is greater than 12 digits when there is a swift code
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
					,RemainingComponents = COUNT(0) OVER (PARTITION BY bbc.BeneficiaryBankDetailID)
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			LEFT JOIN (
				SELECT ibbc.BeneficiaryBankDetailID
					,IBAN = MAX(CASE WHEN ibbc.ComponentType = 'IBAN' THEN ibbc.ComponentValue END)
					,Swift = MAX(CASE WHEN ibbc.ComponentType = 'SWIFT' THEN ibbc.ComponentValue END)
					,AccountNumber = MAX(CASE WHEN ibbc.ComponentType = 'ACC' THEN ibbc.ComponentValue END)
					,SortCode = MAX(CASE WHEN ibbc.ComponentType = 'SORT' THEN ibbc.ComponentValue END)
					,ABA = MAX(CASE WHEN ibbc.ComponentType = 'ABA' THEN ibbc.ComponentValue END)
					,BSB = MAX(CASE WHEN ibbc.ComponentType = 'BSB' THEN ibbc.ComponentValue END)
					,IFSC = MAX(CASE WHEN ibbc.ComponentType = 'IFSC' THEN ibbc.ComponentValue END)
					,Bank = MAX(CASE WHEN ibbc.ComponentType = 'BANK' THEN ibbc.ComponentValue END)
					,Branch = MAX(CASE WHEN ibbc.ComponentType = 'BRANCH' THEN ibbc.ComponentValue END)
				FROM #IdentifiedBeneficiaryBankComponent ibbc
				GROUP BY ibbc.BeneficiaryBankDetailID
				) ibbc
				ON ibbc.BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^[0-9]{3}(?<ACC>[0-9]{10,})$', 0) x   ------3 digits sequence atleaste 10 digits named group called as ACC.
			WHERE bbc.SourceField = 'ACC'
				AND bbc.BusinessUnit = 'YHK'
				AND bbc.PaymentCurrency = 'HKD'
				AND SUBSTRING(ibbc.Swift, 5, 2) = 'HK'
				AND bbc.RemainingComponents	 = 1
				AND x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Split HK Bank Account to use first 3 digits of account number as the bank code if the account number is greater than 12 digits when there is no swift code
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
					,RemainingComponents = COUNT(0) OVER (PARTITION BY bbc.BeneficiaryBankDetailID)
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			LEFT JOIN (
				SELECT ibbc.BeneficiaryBankDetailID
					,IBAN = MAX(CASE WHEN ibbc.ComponentType = 'IBAN' THEN ibbc.ComponentValue END)
					,Swift = MAX(CASE WHEN ibbc.ComponentType = 'SWIFT' THEN ibbc.ComponentValue END)
					,AccountNumber = MAX(CASE WHEN ibbc.ComponentType = 'ACC' THEN ibbc.ComponentValue END)
					,SortCode = MAX(CASE WHEN ibbc.ComponentType = 'SORT' THEN ibbc.ComponentValue END)
					,ABA = MAX(CASE WHEN ibbc.ComponentType = 'ABA' THEN ibbc.ComponentValue END)
					,BSB = MAX(CASE WHEN ibbc.ComponentType = 'BSB' THEN ibbc.ComponentValue END)
					,IFSC = MAX(CASE WHEN ibbc.ComponentType = 'IFSC' THEN ibbc.ComponentValue END)
					,Bank = MAX(CASE WHEN ibbc.ComponentType = 'BANK' THEN ibbc.ComponentValue END)
					,Branch = MAX(CASE WHEN ibbc.ComponentType = 'BRANCH' THEN ibbc.ComponentValue END)
				FROM #IdentifiedBeneficiaryBankComponent ibbc
				GROUP BY ibbc.BeneficiaryBankDetailID
				) ibbc
				ON ibbc.BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(?<BANK>[0-9]{3})(?<ACC>[0-9]{10,})$', 0) x
			WHERE bbc.SourceField = 'ACC'
				AND bbc.BusinessUnit = 'YHK'
				AND bbc.PaymentCurrency = 'HKD'
				AND ibbc.Swift IS NULL
				AND bbc.RemainingComponents	 = 1
				AND x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Determine Account Numbers
			INSERT INTO #IdentifiedBeneficiaryBankComponent
			(ComponentID
			,BeneficiaryBankDetailID
			,ComponentType
			,ComponentValue
			)
			SELECT bbc.ComponentID
				,bbc.BeneficiaryBankDetailID
				,ComponentType = 'ACC'
				,ComponentValue = bbc.FullyCleanedFieldValue
			FROM (
				SELECT bbc.*
					,RemainingComponents = COUNT(0) OVER (PARTITION BY bbc.BeneficiaryBankDetailID)
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			LEFT JOIN (
				SELECT ibbc.BeneficiaryBankDetailID
					,IBAN = MAX(CASE WHEN ibbc.ComponentType = 'IBAN' THEN ibbc.ComponentValue END)
					,Swift = MAX(CASE WHEN ibbc.ComponentType = 'SWIFT' THEN ibbc.ComponentValue END)
					,AccountNumber = MAX(CASE WHEN ibbc.ComponentType = 'ACC' THEN ibbc.ComponentValue END)
					,SortCode = MAX(CASE WHEN ibbc.ComponentType = 'SORT' THEN ibbc.ComponentValue END)
					,ABA = MAX(CASE WHEN ibbc.ComponentType = 'ABA' THEN ibbc.ComponentValue END)
					,BSB = MAX(CASE WHEN ibbc.ComponentType = 'BSB' THEN ibbc.ComponentValue END)
					,IFSC = MAX(CASE WHEN ibbc.ComponentType = 'IFSC' THEN ibbc.ComponentValue END)
					,Bank = MAX(CASE WHEN ibbc.ComponentType = 'BANK' THEN ibbc.ComponentValue END)
					,Branch = MAX(CASE WHEN ibbc.ComponentType = 'BRANCH' THEN ibbc.ComponentValue END)
				FROM #IdentifiedBeneficiaryBankComponent ibbc
				GROUP BY ibbc.BeneficiaryBankDetailID
				) ibbc
				ON ibbc.BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
			WHERE bbc.SourceField = 'ACC'
				AND bbc.SplitIdentifier IS NULL
				AND ibbc.AccountNumber IS NULL
				AND ((ibbc.IBAN IS NOT NULL
						AND ibbc.IBAN LIKE '%' + bbc.FullyCleanedFieldValue + '%')
					OR (ISNUMERIC(bbc.FullyCleanedFieldValue) = 1
						AND (bbc.RemainingComponents = 1
							OR ibbc.Swift IS NOT NULL
							OR ibbc.SortCode IS NOT NULL
							OR ibbc.ABA IS NOT NULL
							OR ibbc.BSB IS NOT NULL
							OR ibbc.IFSC IS NOT NULL
							OR ibbc.Bank IS NOT NULL
							OR ibbc.Branch IS NOT NULL
							)))  

			-- Split IBANs
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			CROSS JOIN (
				SELECT IBANDefs = dbo.UniqueAgg(x.IBANDef, '|')
				FROM (
					SELECT IBANDef = CONCAT(il.CountryCode, '[0-9A-Z]{', il.IBANLength - 2, '}')
					FROM dbo.DQ_IBANLength il
					UNION ALL
					SELECT IBANDef = 'AU[0-9A-Z]{12,}'
					) x
				) i		
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, CONCAT('^(.*)(?<![A-Z\(])(?:IBAN(?:No|Number|#)?|\(IBAN(?:No|Number|#)?\)):?(', i.IBANDefs, ')$'), 0) x
			WHERE x.MatchGroup != 0
				AND NULLIF(x.Match, '') IS NOT NULL
				AND bbc.SplitIdentifier IS NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Split labelled ABAs
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(.*)(?<![A-Z])(?:ABA|(?:(?:ABA|Bank)?Routing(?:andTransitNumber|No|Number|#))):?(?<ABA>[0-9]{9})$', 0) x
			WHERE x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL
				AND NULLIF(x.Match, '') IS NOT NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Split labelled sort codes
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(.*)Sort(?:Code)?:?(?<SORT>[0-9]{6})$', 0) x
			WHERE x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL
				AND NULLIF(x.Match, '') IS NOT NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Split labelled IFSC codes
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(.*)(?<![A-Z])(?:BankIFSCode|IFSCCode|IFSC):?(?<IFSC>[A-Z]{4}0[0-9A-Z]{6})$', 0) x
			WHERE x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL
				AND NULLIF(x.Match, '') IS NOT NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Split labelled account numbers
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(.*)(?<![A-Z])(?:AC|ACNo|Account|Acc[ount]*Number):?(?<ACC>[0-9]*)$', 0) x
			WHERE x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL
				AND NULLIF(x.Match, '') IS NOT NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Split labelled ABA and Chips
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(?<ABA>.*)ABAChips(?<CHIPS>[0-9]*)$', 0) x
			WHERE x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL
				AND NULLIF(x.Match, '') IS NOT NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Split labelled Chips
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(.*)(?:Chips|ChipUID)(?<CHIPS>[0-9]*)$', 0) x
			WHERE x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL
				AND NULLIF(x.Match, '') IS NOT NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Split labelled BankCode and Branchcode for SG/HK with a Swift Code
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			INNER JOIN #IdentifiedBeneficiaryBankComponent ibbcs
				ON ibbcs.BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				AND ibbcs.ComponentType = 'SWIFT'
				AND SUBSTRING(ibbcs.ComponentValue, 5, 2) IN ('SG', 'HK')
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(?<![A-Z])Bank(?:Code)?Branch(?:Code|No|Number):?(?<BANK>[0-9]{3,4})(?<BRANCH>[0-9]{3})$', 0) x
			WHERE bbc.SourceField != 'ACC'
				AND x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL
				AND NULLIF(x.Match, '') IS NOT NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Split Labelled BSB/BranchCode (with AU Swiftcode)
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			INNER JOIN #IdentifiedBeneficiaryBankComponent ibbc
				ON ibbc.BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				AND ibbc.ComponentType = 'SWIFT'
				AND SUBSTRING(ibbc.ComponentValue, 5, 2) = 'AU'
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(.*)(?:BSB|BSBN|BSBNo|BranchCode|BranchNo|BranchNumber):?(?<BSB>[0-9]*)$', 0) x
			WHERE x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL
				AND NULLIF(x.Match, '') IS NOT NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Split Labelled BranchCode
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(.*)(?<![A-Z])(?:BranchCode|BranchNo|BranchNumber):?(?<BRANCH>[0-9]*)$', 0) x
			WHERE x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL
				AND NULLIF(x.Match, '') IS NOT NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Split Labelled BankCode
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(.*)(?<![A-Z])Bank(Code)?:?(?<BANK>[0-9]*)$', 0) x
			WHERE x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL
				AND NULLIF(x.Match, '') IS NOT NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Split Unlabelled BankCode and Branchcode for SG/HK with a Swift Code or paying in SGD
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbcs
				ON ibbcs.BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				AND ibbcs.ComponentType = 'SWIFT'
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(?<BANK>[0-9]{3,4})(?<BRANCH>[0-9]{3})?$', 0) x
			WHERE bbc.SourceField != 'ACC'
				AND x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL
				AND NULLIF(x.Match, '') IS NOT NULL
				AND (SUBSTRING(ibbcs.ComponentValue, 5, 2) IN ('SG', 'HK')
					OR (ibbcs.BeneficiaryBankDetailID IS NULL
						AND bbc.PaymentCurrency = 'SGD'))

			-- Split Unlabelled BankCode and Branchcode for TH with a Swift Code or paying in THB
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbcs
				ON ibbcs.BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				AND ibbcs.ComponentType = 'SWIFT'
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(?<BANK>[0-9]{3})(?<BRANCH>[0-9]{4})?$', 0) x
			WHERE bbc.SourceField != 'ACC'
				AND x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL
				AND NULLIF(x.Match, '') IS NOT NULL
				AND (SUBSTRING(ibbcs.ComponentValue, 5, 2) IN ('TH')
					OR (ibbcs.BeneficiaryBankDetailID IS NULL
						AND bbc.PaymentCurrency = 'THB'))

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Split Labelled BIC Code (Swift Code)
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(.*)(?<![A-Z])(?:BICCode|BIC|CodeBIC\(BankIdentifierCode\)|IBANBIC|SortCode):?(?<SWIFT>[A-Z]{6}[0-9A-Z]{2}(?:[0-9A-Z]{3})?)$', 0) x
			WHERE x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL
				AND NULLIF(x.Match, '') IS NOT NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Remove bracketed description from end
			INSERT INTO #BeneficiaryBankComponent
			(SplitFromComponentID
			,BeneficiaryBankDetailID
			,PaymentCurrency
			,BusinessUnit
			,SourceField
			,SplitIdentifier
			,FieldValue
			,SpaceFreeFieldValue
			,FullyCleanedFieldValue
			)
			SELECT SplitFromComponentID = bbc.ComponentID
				,BeneficiaryBankDetailID = bbc.BeneficiaryBankDetailID
				,PaymentCurrency = bbc.PaymentCurrency
				,BusinessUnit = bbc.BusinessUnit
				,SourceField = bbc.SourceField
				,SplitIdentifier = NULLIF(x.MatchGroupName, CAST(x.MatchGroup AS NVARCHAR(20)))
				,FieldValue = x.Match
				,SpaceFreeFieldValue = x.Match
				,FullyCleanedFieldValue = x.Match
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			CROSS APPLY dbo.Regex(bbc.FullyCleanedFieldValue, '^(.*)\([^\)]*\)$', 1) x
			WHERE x.MatchGroup != 0
				AND bbc.SplitIdentifier IS NULL
				AND NULLIF(x.Match, '') IS NOT NULL

			SET @SplitCount = @SplitCount + @@ROWCOUNT

			-- Record components that were positively identified during splitting
			INSERT INTO #IdentifiedBeneficiaryBankComponent
			(ComponentID
			,BeneficiaryBankDetailID
			,ComponentType
			,ComponentValue
			)
			SELECT bbc.ComponentID
				,bbc.BeneficiaryBankDetailID
				,ComponentType = bbc.SplitIdentifier
				,ComponentValue = bbc.FullyCleanedFieldValue
			FROM (
				SELECT bbc.*
				FROM #BeneficiaryBankComponent bbc
				LEFT JOIN #BeneficiaryBankComponent bbc2
					on bbc2.SplitFromComponentID = bbc.ComponentID
				LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
					on ibbc.ComponentID = bbc.ComponentID
				WHERE bbc2.SplitFromComponentID IS NULL
					AND ibbc.ComponentID IS NULL
				) bbc
			WHERE bbc.SplitIdentifier IS NOT NULL

			SET @lProcess = CAST(SIGN(@SplitCount) AS BIT)
		END

		-- Record any remaining undefined components
		INSERT INTO #IdentifiedBeneficiaryBankComponent
		(ComponentID
		,BeneficiaryBankDetailID
		,ComponentType
		,ComponentValue
		)
		SELECT bbc.ComponentID
			,bbc.BeneficiaryBankDetailID
			,ComponentType = 'XX' + bbc.SourceField
			,ComponentValue = bbc.FieldValue
		FROM (
			SELECT bbc.*
			FROM #BeneficiaryBankComponent bbc
			LEFT JOIN #BeneficiaryBankComponent bbc2
				on bbc2.SplitFromComponentID = bbc.ComponentID
			LEFT JOIN #IdentifiedBeneficiaryBankComponent ibbc
				on ibbc.ComponentID = bbc.ComponentID
			WHERE bbc2.SplitFromComponentID IS NULL
				AND ibbc.ComponentID IS NULL
			) bbc

		-- pivot all of the identified and remaining unidentified components for easier reference and attach to the payments again
		DROP TABLE IF EXISTS #PaymentBeneficiaryBaseIdentified

		SELECT x.PaymentID
			,x.BeneficiaryBankDetailID
			,x.BeneficiaryBankDetailInstance
			,x.IBAN
			,x.Swift
			,x.AccountNumber
			,x.AccountNumberLength
			,x.SortCode
			,x.ABA
			,x.CHIPSUniversalID
			,x.CHIPSParticipant
			,x.UnidentifiedCHIPS
			,x.BSB
			,x.IFSC
			,x.Bank
			,x.Branch
			,x.UnidentifiedAccount
			,x.UnidentifiedABA
			,x.UnidentifiedSwift
			,x.BankCountry
			,x.BankCity
			,x.BranchName
			,x.BankName
			,x.LocalClearingBank
		INTO #PaymentBeneficiaryBaseIdentified
		FROM (
			SELECT gp.PaymentID
				,pbb.BeneficiaryBankDetailID
				,pbb.BeneficiaryBankDetailInstance
				,ibbc.IBAN
				,ibbc.Swift
				,AccountNumber = ibbc.AccountNumber
				,AccountNumberLength = LEN(ibbc.AccountNumber)
				,ibbc.SortCode
				,ibbc.ABA
				,CHIPSUniversalID = CASE WHEN ibbc.CHIPS LIKE '[0-9][0-9][0-9][0-9][0-9][0-9]' THEN ibbc.CHIPS END
				,CHIPSParticipant = CASE WHEN ibbc.CHIPS LIKE '[0-9][0-9][0-9][0-9]' THEN ibbc.CHIPS END
				,UnidentifiedCHIPS = CASE WHEN ibbc.CHIPS NOT LIKE '[0-9][0-9][0-9][0-9][0-9][0-9]' AND ibbc.CHIPS NOT LIKE '[0-9][0-9][0-9][0-9]' THEN ibbc.CHIPS END
				,ibbc.BSB
				,ibbc.IFSC
				,Bank = COALESCE(ibbc.Bank collate database_default, sbcm.BankCode collate database_default)
				,ibbc.Branch
				,ibbc.UnidentifiedAccount
				,ibbc.UnidentifiedABA
				,ibbc.UnidentifiedSwift
				,BankCountry = COALESCE(s.BankCountry collate database_default, sc.BankCountry collate database_default ,LEFT(ibbc.IBAN, 2), SUBSTRING(ibbc.Swift, 5, 2), dbc.Country) collate database_default
				,BankCity = s.BankCity
				,BranchName = COALESCE(s.Branch, sc.Branch) collate database_default
				,BankName = COALESCE(s.Bank, sc.Bank) collate database_default
				,LocalClearingBank = lcb.LocalClearingBank
				,DefaultBankCountryPriority = ROW_NUMBER() OVER (PARTITION BY gp.PaymentID ORDER BY dbc.ApplicationPriority)
			FROM #GeniusPayment gp
			INNER JOIN #PaymentBusinessUnitMap pbum
				ON pbum.PaymentID = gp.PaymentID
			LEFT JOIN #PaymentBeneficiaryBase pbb
				ON pbb.PaymentID = gp.PaymentID
			LEFT JOIN (
				SELECT ibbc.BeneficiaryBankDetailID
					,IBAN = MAX(CASE WHEN ibbc.ComponentType = 'IBAN' THEN ibbc.ComponentValue END)
					,Swift = MAX(CASE WHEN ibbc.ComponentType = 'SWIFT' THEN ibbc.ComponentValue END)
					,AccountNumber = MAX(CASE WHEN ibbc.ComponentType = 'ACC' THEN ibbc.ComponentValue END)
					,SortCode = MAX(CASE WHEN ibbc.ComponentType = 'SORT' THEN ibbc.ComponentValue END)
					,ABA = MAX(CASE WHEN ibbc.ComponentType = 'ABA' THEN ibbc.ComponentValue END)
					,CHIPS = MAX(CASE WHEN ibbc.ComponentType = 'CHIPS' THEN ibbc.ComponentValue END)
					,BSB = MAX(CASE WHEN ibbc.ComponentType = 'BSB' THEN ibbc.ComponentValue END)
					,IFSC = MAX(CASE WHEN ibbc.ComponentType = 'IFSC' THEN ibbc.ComponentValue END)
					,Bank = MAX(CASE WHEN ibbc.ComponentType = 'BANK' THEN ibbc.ComponentValue END)
					,Branch = MAX(CASE WHEN ibbc.ComponentType = 'BRANCH' THEN ibbc.ComponentValue END)
					,UnidentifiedAccount = MAX(CASE WHEN ibbc.ComponentType = 'XXACC' THEN ibbc.ComponentValue END)
					,UnidentifiedABA = MAX(CASE WHEN ibbc.ComponentType = 'XXABA' THEN ibbc.ComponentValue END)
					,UnidentifiedSwift = MAX(CASE WHEN ibbc.ComponentType = 'XXSWFT' THEN ibbc.ComponentValue END)
				FROM #IdentifiedBeneficiaryBankComponent ibbc
				GROUP BY ibbc.BeneficiaryBankDetailID
				) ibbc
				ON ibbc.BeneficiaryBankDetailID = pbb.BeneficiaryBankDetailID
			LEFT JOIN dbo.DQ_Swift s
				ON s.SwiftCode collate database_default = ibbc.Swift collate database_default
			LEFT JOIN dbo.DQ_SortCode sc
				ON sc.SortCode collate database_default= ibbc.SortCode collate database_default
			LEFT JOIN dbo.DQ_LocalClearingBank lcb
				ON lcb.SwiftCode collate database_default = ibbc.Swift collate database_default
	 LEFT JOIN dbo.DQ_DefaultBankCountry dbc
				ON dbc.Currency  collate database_default= gp.Payment_Currency collate database_default
				AND COALESCE(dbc.BusinessUnit collate database_default, pbum.BusinessUnit  collate database_default)   = pbum.BusinessUnit collate database_default
	 
		LEFT JOIN dbo.DQ_SwiftBankCodeMap sbcm
				ON sbcm.SwiftCode  collate database_default= LEFT(ibbc.Swift, 8) collate database_default
			) x
		WHERE DefaultBankCountryPriority = 1
		
		
	

		-- Gather together all of the useful information regarding the processing of each payment - this information will be useful for reporting
	 	-- Start a transaction for the creation of entries in the permanent tables
		--BEGIN TRANSACTION

		-- Create the ProcessingBatch entry
		INSERT INTO dbo.DQ_ProcessingBatch
		(ProcessingBatchID
		,BatchDate
		)
		SELECT ProcessingBatchID = pb.ProcessingBatchID
			,BatchDate = pb.BatchDate
		FROM #ProcessingBatch pb	
		 
		INSERT INTO EDW_PREPROD.dbo.bank_att_check_processed_genius 
			(ProcessedPaymentID
			,Branch
			,EDWBranch
			,Policy_Number
			,Claim_Number
			,DateOfLoss
			,Carrier
			,Insured
			,Movement_Type
			,Payment_Type
			,Payment_Currency
			,Original_Payment_Currency
			,Payment_Amount
			,PayeeCode
			,Payee
			,PayeeLegalName
			,PayeeLegalName2
			,Account_Number_original
			,ABA_Number_original
			,Swift_Code_original
			,Vetted_By
			,Vetted_On
			,Address
			,Email_Notification
			,Account_Contact
			,Contact_Phone
			,Entered_By
			,Entered_On
			,Authorized_On
			,Further_Credit
			,Transaction_Date
			,Authorized_By
			,Their_Reference
			,Broker
			,AccountCode
			,AccountName
			,AuditNumber
			,Claim_Trans_Description
			,Claim_Surrogate_Number
			,Claim_Mvmt_Type_2
			,Claim_Section
			,DerivedIBAN
			,DerivedSwift
			,DerivedAccountNumber
			,DerivedAccountNumberLength
			,DerivedSortCode
			,DerivedABA
			,DerivedCHIPSUniversalID
			,DerivedCHIPSParticipant
			,DerivedBSB
			,DerivedIFSC
			,DerivedBank
			,DerivedBranch
			,DerivedBankCountry
			,DerivedBankCity
			,DerivedBranchName
			,DerivedBankName
			,DerivedLocalClearingBank
			,UnidentifiedCHIPS
			,UnidentifiedAccount
			,UnidentifiedABA
			,UnidentifiedSwift
			--,BeneficiaryBankDetailID
			--,PaymentFileID
			,ProcessingBatchID
			--,PaymentBankAccount
			,CLM_CD
		    ,SEC_CD
			,CLM_TRN_HDR_CD
			,CLM_TRN_AMT_CD
                        ,Load_Date
	                ,Claims_Title_Extension
			,Cause_of_Loss 
	                ,BRKR_CD
	,ExcludeReason

			)

		SELECT ProcessedPaymentID = gp.PaymentID
			,Branch = gp.Branch
			,EDWBranch = gp.EDWBranch
			,Policy_Number = gp.Policy_Number
			,Claim_Number = gp.Claim_Number
			,DateOfLoss = gp.DateOfLoss
			,Carrier = gp.Carrier
			,Insured = gp.Insured
			,Movement_Type = gp.Movement_Type
			,Payment_Type = gp.Payment_Type
			,Payment_Currency = gp.Payment_Currency
			,Original_Payment_Currency = gp.Original_Payment_Currency
			,Payment_Amount = gp.Payment_Amount
			,PayeeCode = gp.PayeeCode
			,Payee = gp.Payee
			,PayeeLegalName = gp.PayeeLegalName
			,PayeeLegalName2 = gp.PayeeLegalName2
			,Account_Number = gp.Account_Number
			,ABA_Number = gp.ABA_Number    -----original
			,Swift_Code = gp.Swift_Code
			,Vetted_By = gp.Vetted_By
			,Vetted_On = gp.Vetted_On
			,Address = gp.Address
			,Email_Notification = gp.Email_Notification
			,Account_Contact = gp.Account_Contact
			,Contact_Phone = gp.Contact_Phone
			,Entered_By = gp.Entered_By
			,Entered_On = gp.Entered_On
			,Authorized_On = gp.Authorized_On
			,Further_Credit = gp.Further_Credit
			,Transaction_Date = gp.Transaction_Date
			,Authorized_By = gp.Authorized_By
			,Their_Reference = gp.Their_Reference
			,Broker = gp.Broker
			,AccountCode = gp.AccountCode
			,AccountName = gp.AccountName
			,AuditNumber = gp.AuditNumber
			,Claim_Trans_Description = gp.Claim_Trans_Description
			,Claim_Surrogate_Number = gp.Claim_Surrogate_Number
			,Claim_Mvmt_Type_2 = gp.Claim_Mvmt_Type_2
			,Claim_Section = gp.Claim_Section
			,DerivedIBAN = pbbi.IBAN
			,DerivedSwift = pbbi.Swift
			,DerivedAccountNumber = pbbi.AccountNumber
			,DerivedAccountNumberLength = pbbi.AccountNumberLength
			,DerivedSortCode = pbbi.SortCode
			,DerivedABA = pbbi.ABA
			,DerivedCHIPSUniversalID = pbbi.CHIPSUniversalID
			,DerivedCHIPSParticipant = pbbi.CHIPSParticipant
			,DerivedBSB = pbbi.BSB
			,DerivedIFSC = pbbi.IFSC
			,DerivedBank = pbbi.Bank
			,DerivedBranch = pbbi.Branch
			,DerivedBankCountry = pbbi.BankCountry
			,DerivedBankCity = pbbi.BankCity
			,DerivedBranchName = pbbi.BranchName
			,DerivedBankName = pbbi.BankName
			,DerivedLocalClearingBank = pbbi.LocalClearingBank
			,UnidentifiedCHIPS = pbbi.UnidentifiedCHIPS
			,UnidentifiedAccount = pbbi.UnidentifiedAccount
			,UnidentifiedABA = pbbi.UnidentifiedABA
			,UnidentifiedSwift = pbbi.UnidentifiedSwift
		     --,'1' as BeneficiaryBankDetailID --= bbd.BeneficiaryBankDetailID Not required but need to change ddl and drop this field. Need toconfirm
			-- ,'1' as PaymentFileID --= pf.PaymentFileID Not required but need to change ddl and drop this field. Need toconfirm
			 ,ProcessingBatchID = pb.ProcessingBatchID  
			-- ,'1' as PaymentBankAccount --= obm.B4BOwnBank -- Not required but need to change ddl and drop this field Need toconfirm  ---will remove these fields
		    ,gp.CLM_CD
		    ,gp.SEC_CD
			,gp.CLM_TRN_HDR_CD
			,gp.CLM_TRN_AMT_CD
            ,Load_Date = @Loadtime
	        ,gp.Claims_Title_Extension
            ,gp.Cause_of_Loss
	        ,gp.BRKR_CD
	        ,gp.ExcludeReason
		FROM #GeniusPayment gp
		CROSS JOIN #ProcessingBatch pb
		LEFT JOIN #PaymentBeneficiaryBaseIdentified pbbi
			ON pbbi.PaymentID = gp.PaymentID

		
