
CREATE VIEW [stg].[vwInvestment]
AS

	SELECT CIC
		, Position
		, Security_ID
		, Ratings_Agency
		, LEH_External_Rating
		, ISSUER_LEI
		, ISSUER_NAME
		, Currency       
		, Country_Inssuance
		, summary.FILENAME
		, summary.CREATE_DATE
		, summary.ASOF_DATE
		, CAST(Modified_Dur AS NUMERIC(38,5)) AS Modified_Dur
		, CAST(Effective_Dur AS NUMERIC(38,5)) AS Effective_Dur
		, CAST(Spread_Dur AS NUMERIC(38,5)) AS Spread_Dur
		, CAST(Effective_Convexity AS NUMERIC(38,5)) AS Effective_Convexity
		, CAST(WAL AS NUMERIC(38,5)) AS WAL
		, CAST(Yield_to_maturity AS NUMERIC(38,5)) AS Yield_to_maturity
		, CAST(OAS AS NUMERIC(38,5)) AS OAS
		, CAST(Original_Face AS NUMERIC(38,5)) AS Original_Face
		, CAST(Current_Face AS NUMERIC(38,5)) AS Current_Face
		, CAST(Market_Price AS NUMERIC(38,5)) AS Market_Price
		, CAST(Dirty_Price AS NUMERIC(38,5)) AS Dirty_Price
		, CAST(Base_Clean_MV AS NUMERIC(38,5)) AS Base_Clean_MV
		, CAST(Local_Clean_MV AS NUMERIC(38,5)) AS Local_Clean_MV
		, CAST(Base_Ful_MV AS NUMERIC(38,5)) AS Base_Ful_MV
		, CAST(Local_Full_MV AS NUMERIC(38,5)) AS Local_Full_MV
		, CAST(FX_Rate AS NUMERIC(38,5)) AS FX_Rate
		, CAST(Local_Accrued AS NUMERIC(38,5)) AS Local_Accrued
		, CAST(Accrued_Interest AS NUMERIC(38,5)) AS Accrued_Interest
		, CAST(REPLACE(Total_Par,',','') AS NUMERIC(38,5)) AS Total_Par
		, CAST(Percent_Par AS NUMERIC(38,5)) AS Percent_Par
		, CAST(Structured_Product_Type AS NUMERIC(38,5)) AS Structured_Product_Type
		, CAST(Capital_Protection AS NUMERIC(38,5)) AS Capital_Protection
		, CAST(REPLACE(Collateral_Current_Balance,',','') AS NUMERIC(38,5)) AS Collateral_Current_Balance
		, CAST(Collateral_Type AS NUMERIC(38,5)) AS Collateral_Type
		, CAST(Underlying AS NUMERIC(38,5)) AS Underlying
		, CAST(Callable_or_Putable AS NUMERIC(38,5)) AS Callable_or_Putable
		, CAST(Fixed_Annual AS NUMERIC(38,5)) AS Fixed_Annual
		, CAST(Attachment_Point AS NUMERIC(38,5)) AS Attachment_Point
		, CAST(Detachment_Point AS NUMERIC(38,5)) AS Detachment_Point
		, CAST(Prepayment AS NUMERIC(38,5)) AS Prepayment
		, CAST(Counterparty_ID AS NUMERIC(38,5)) AS Counterparty_ID
		, CAST(Counterparty_Group AS NUMERIC(38,5)) AS Counterparty_Group
		, CAST(Counterparty_LEI AS NUMERIC(38,5)) AS Counterparty_LEI
		, CAST(Ult_Counterparty_LEI AS NUMERIC(38,5)) AS Ult_Counterparty_LEI
		, CAST(Counterparty_Code AS NUMERIC(38,5)) AS Counterparty_Code
		, CAST(Ult_Counterparty_Code AS NUMERIC(38,5)) AS Ult_Counterparty_Code
		, CAST(External_Rating AS NUMERIC(38,5)) AS External_Rating
		, CAST(External_Rating_Agency AS NUMERIC(38,5)) AS External_Rating_Agency
		, CAST(Identification_Code AS NUMERIC(38,5)) AS Identification_Code
		, CAST(Option_Delta AS NUMERIC(38,5)) AS Option_Delta
		, CAST(Notional_Amount AS NUMERIC(38,5)) AS Notional_Amount
		, CAST(Long_or_Short AS NUMERIC(38,5)) AS Long_or_Short
		, CAST(Contract_Dimension AS NUMERIC(38,5)) AS Contract_Dimension
		, CAST(Trigger_Value AS NUMERIC(38,5)) AS Trigger_Value
		, CAST(Swap_Receive_Leg_Cur AS NUMERIC(38,5)) AS Swap_Receive_Leg_Cur
		, CAST(Swap_Pay_Leg_Cur AS NUMERIC(38,5)) AS Swap_Pay_Leg_Cur
		, CAST(Trade_Date AS NUMERIC(38,5)) AS Trade_Date
		, CAST(Unwind_Trigger AS NUMERIC(38,5)) AS Unwind_Trigger
		, CAST(Max_Loss_Unwinding AS NUMERIC(38,5)) AS Max_Loss_Unwinding
	FROM AW_SRC.blackrock.awflat_solv2_qrt_data fct
		CROSS JOIN AW_SRC.blackrock.awflat_solv2_qrt_summary summary


