CREATE VIEW genius.genius_users
AS
SELECT     T8T8ID AS genius_user_id, T8T8UN AS genius_user_name, T8T9UG AS GGN_claim_user_grade, T8MABN AS branch_name_code, 
                      T8DPCD AS department_code, T8T6GC AS GGN_claim_ath_lvl_grp_cde, T8KMPT AS printer, T8NUCD AS name_usage_type_code, 
                      T8T8P1 AS office_address_part_1, T8T8P2 AS office_address_part_2, T8T8F1 AS user_flag_1, T8T8F2 AS user_flag_2, T8T8F3 AS user_flag_3, 
                      T8T8F4 AS user_flag_4, T8T8F5 AS user_flag_5, T8T8F6 AS user_flag_6, T8T8F7 AS user_flag_7, T8T8F8 AS user_flag_8, 
                      T8A101 AS superior_genius_user_id, T8A102 AS UW_class_name
FROM         AW_SRC.genius.ZKT8DF00_User
