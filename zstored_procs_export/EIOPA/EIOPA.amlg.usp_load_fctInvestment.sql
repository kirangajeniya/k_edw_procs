-- Database: EIOPA
-- Schema: amlg
-- Procedure: usp_load_fctInvestment


CREATE PROCEDURE amlg.usp_load_fctInvestment
AS

INSERT INTO amlg.fctInvestment (
		SKey_dimSecurity
		, SKey_dimBlackrockSourceFile
		, SKey_dimPartnerDetails
		, SKey_dimCicCode
		, SKey_dimCreditQuality
		, SKey_dimIssuer
		, SKey_dimCurrency
		, SKey_dimCountry
		, Skey_InsertAuditKey
		, Skey_AsofDate
		, Skey_CreateDate
		, Modified_Dur
		, Effective_Dur
		, Spread_Dur
		, Effective_Convexity
		, WAL
		, Yield_to_maturity
		, OAS
		, Original_Face
		, Current_Face
		, Market_Price
		, Dirty_Price
		, Base_Clean_MV
		, Local_Clean_MV
		, Base_Ful_MV
		, Local_Full_MV
		, FX_Rate
		, Local_Accrued
		, Accrued_Interest
		, Total_Par
		, Percent_Par
		, Structured_Product_Type
		, Capital_Protection
		, Collateral_Current_Balance
		, Collateral_Type
		, Underlying
		, Callable_or_Putable
		, Fixed_Annual
		, Attachment_Point
		, Detachment_Point
		, Prepayment
		, Counterparty_ID
		, Counterparty_Group
		, Counterparty_LEI
		, Ult_Counterparty_LEI
		, Counterparty_Code
		, Ult_Counterparty_Code
		, External_Rating
		, External_Rating_Agency
		, Identification_Code
		, Option_Delta
		, Notional_Amount
		, Long_or_Short
		, Contract_Dimension
		, Trigger_Value
		, Swap_Receive_Leg_Cur
		, Swap_Pay_Leg_Cur
		, Trade_Date
		, Unwind_Trigger
		, Max_Loss_Unwinding
)

SELECT sec.SKey AS SKey_dimSecurity
	, bsf.SKey AS SKey_dimBlackrockSourceFile
	, pd.SKey AS SKey_dimPartnerDetails
	, cc.SKey AS SKey_dimCicCode
	, cq.SKey AS SKey_dimCreditQuality
	, iss.SKey AS SKey_dimIssuer
	, COALESCE(curr.CurrencyKey, 0) AS SKey_dimCurrency
	, COALESCE(cntry.CountryKey, 0) AS SKey_dimCountry
	, dtInsert.DateKey AS Skey_InsertAuditKey
	, dtAsof.DateKey AS Skey_AsofDate
	, dtCreate.DateKey AS Skey_CreateDate
	, fct.Modified_Dur
	, fct.Effective_Dur
	, fct.Spread_Dur
	, fct.Effective_Convexity
	, fct.WAL
	, fct.Yield_to_maturity
	, fct.OAS
	, fct.Original_Face
	, fct.Current_Face
	, fct.Market_Price
	, fct.Dirty_Price
	, fct.Base_Clean_MV
	, fct.Local_Clean_MV
	, fct.Base_Ful_MV
	, fct.Local_Full_MV
	, fct.FX_Rate
	, fct.Local_Accrued
	, fct.Accrued_Interest
	, fct.Total_Par
	, fct.Percent_Par
	, fct.Structured_Product_Type
	, fct.Capital_Protection
	, fct.Collateral_Current_Balance
	, fct.Collateral_Type
	, fct.Underlying
	, fct.Callable_or_Putable
	, fct.Fixed_Annual
	, fct.Attachment_Point
	, fct.Detachment_Point
	, fct.Prepayment
	, fct.Counterparty_ID
	, fct.Counterparty_Group
	, fct.Counterparty_LEI
	, fct.Ult_Counterparty_LEI
	, fct.Counterparty_Code
	, fct.Ult_Counterparty_Code
	, fct.External_Rating
	, fct.External_Rating_Agency
	, fct.Identification_Code
	, fct.Option_Delta
	, fct.Notional_Amount
	, fct.Long_or_Short
	, fct.Contract_Dimension
	, fct.Trigger_Value
	, fct.Swap_Receive_Leg_Cur
	, fct.Swap_Pay_Leg_Cur
	, fct.Trade_Date
	, fct.Unwind_Trigger
	, fct.Max_Loss_Unwinding
FROM EIOPA.stg.vwInvestment fct
	   INNER JOIN amlg.dimSecurity sec
			  ON sec.BKey = fct.Security_ID
       INNER JOIN amlg.dimCicCode cc
              ON cc.BKey = SUBSTRING(fct.CIC,3,2)
       INNER JOIN amlg.dimPartnerDetails pd
              ON pd.BKey = UPPER(LEFT(REPLACE(fct.Position,' ',''), 4) 
                                  + CONVERT(VARCHAR(32), LEN(fct.Position))
                                  + SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                         ( ISNULL(CONVERT( VARCHAR(100), fct.Position),
                                         'NULL')
                                         ))), 3, 4))
       LEFT JOIN amlg.dimCreditQuality cq
              ON cq.Bkey = COALESCE(REPLACE(fct.Ratings_Agency + fct.LEH_External_Rating, ' ', ''), 'UNKNOWNXX')
       INNER JOIN amlg.dimIssuer iss
              ON iss.BKey = COALESCE(fct.Issuer_LEI, SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
																		 ( ISNULL(CAST(fct.Issuer_Name AS VARCHAR(100)),
																		  'NULL')
																		  ))), 3,
								  32), 'NULL Reference')
       LEFT JOIN amlg.dimCurrency curr
              ON curr.CurrencyCode = fct.Currency
       LEFT JOIN amlg.dimCountry cntry
              ON cntry.IsoAlpha2Code = fct.Country_Inssuance
       INNER JOIN amlg.dimBlackrockSourceFile bsf
              ON bsf.BKey = fct.FILENAME
	   INNER JOIN amlg.dimDate dtAsof
			  ON dtAsof.date = CONVERT(DATETIME, fct.ASOF_DATE, 101)
	   INNER JOIN amlg.dimDate dtCreate
			  ON dtCreate.date = CONVERT(DATETIME, fct.CREATE_DATE, 101)
	   INNER JOIN amlg.dimDate dtInsert
			  ON dtInsert.date = CONVERT(VARCHAR(30), GETDATE(), 101)		
WHERE 1 = 1 
AND cc.IsCurrent = 1
AND pd.IsCurrent = 1
AND cq.IsCurrent = 1
AND iss.IsCurrent = 1
AND curr.IsCurrent = 1
AND cntry.IsCurrent = 1
AND bsf.IsCurrent = 1
AND bsf.SKey NOT IN (SELECT DISTINCT SKey_dimBlackrockSourceFile FROM amlg.fctInvestment)

