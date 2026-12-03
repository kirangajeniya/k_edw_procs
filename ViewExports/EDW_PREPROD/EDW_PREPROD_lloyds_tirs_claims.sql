   CREATE VIEW lloyds.tirs_claims
            AS
                ( SELECT    t1.policy_number ,
							t1.accounting_period_date as claim_movement_date,
							t1.accounting_period_date ,
                            t1.accounting_period ,
                            t1.accounted_to_date ,
                            CAST(t1.outstanding_loss_position AS money) AS outstanding_loss_position ,
                            CAST(t1.outstanding_loss_position_USD AS money) AS outstanding_loss_position_USD ,
                            t1.EXCHANGE_RATE AS exchange_rate ,
                            CAST(ISNULL(t1.outstanding_loss_position
                                   - t2.outstanding_loss_position,
                                   t1.outstanding_loss_position) AS money ) AS outstanding_loss_movement ,
                            CAST(ISNULL(t1.outstanding_loss_position_USD
                                   - t2.outstanding_loss_position_USD,
                                   t1.outstanding_loss_position_USD) AS money ) AS outstanding_loss_movement_USD ,
                            t1.tirs_currency_name ,
                            cc.currency_code ,
							cc.currency_code AS settlement_currency_code,
							t1.exchange_rate AS settlement_exchange_rate,
							cc.currency_code AS reserve_currency_code,
							t1.exchange_rate AS reserve_exchange_rate,
							cc.currency_code AS original_currency_code,
							t1.exchange_rate AS original_exchange_rate,
							--cc.currency_code AS original_currency_code,
							t1.exchange_rate AS paid_exchange_rate,
							t1.is_external AS claims_processed_flag,
                            t1.LAE,
							t1.LAE_USD,
							t1.OS_LOSS_EXP,
							t1.OS_LOSS_EXP_USD,
							-- loss paid
							t1.loss_paid , 
							t1.loss_paid AS total_loss_paid, -- TotalPaidOriginal
                            t1.loss_paid AS AuthNetLossAndALAEPaid ,
							t1.loss_paid AS IndemnityTIRSOriginal ,
							t1.loss_paid AS total_incurred_original, -- TotalIncurredOriginal
							-- loss paid USD
							t1.loss_paid_USD, 
                            t1.loss_paid_USD AS total_loss_paid_USD, -- TotalPaidUSD
							t1.loss_paid_USD AS IndemnityTIRSUSD ,
                            t1.loss_paid_USD AS total_incurred_USD, -- TotalIncurredUSD
							-- hard coded crap 
							NULL AS isRI ,
							0.00 AS RI_override,
							0.00 as total_outstanding_settlement,	
							0.00 as total_incurred_settlement,
							'' AS catastrophy_code,
							CAST('01/01/1900' AS date) AS date_of_loss ,
							CAST('01/01/1900' AS date) AS claim_advised_date ,
                            'NA' AS severity_code,
							'' AS claim_movement_key ,		
							'TIRS' as policy_source,
							'Assumed' as business_type	,
							'Indemnity' AS payment_type_code ,
                            'NA' AS loss_description ,
                            'NA' AS event_code,
                            'NA' AS claim_reference	,
								cc.tirs_currency_code								
                 -- SELECT * 
				  FROM      Sandbox.nreilly.tirs_claims t1
                            LEFT JOIN Sandbox.nreilly.tirs_claims t2 ON t1.accounting_period_key
                                                              - 1 = t2.accounting_period_key
                                                              AND t1.tirs_currency_code = t2.tirs_currency_code
                                                              AND t1.policy_number = t2.policy_number
							LEFT JOIN Sandbox.nreilly.stage_tirs_currency_codes cc ON t1.tirs_currency_code = cc.tirs_currency_code  COLLATE database_default
          --        WHERE     t1.policy_number = '133092011'
			--ORDER BY t1.policy_number , t1.tirs_currency_code , t1.accounting_period_date
                            
                )

