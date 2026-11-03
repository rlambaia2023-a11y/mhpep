CREATE TRIGGER trg_stock_movement AFTER INSERT ON public.stock_movements FOR EACH ROW EXECUTE FUNCTION apply_stock_movement();
CREATE TRIGGER trg_protect_member BEFORE UPDATE ON public.clinic_members FOR EACH ROW EXECUTE FUNCTION protect_member_fields();
CREATE TRIGGER trg_protect_patient_self BEFORE UPDATE ON public.patients FOR EACH ROW EXECUTE FUNCTION protect_patient_self();
CREATE TRIGGER checkin_limits BEFORE INSERT ON public.weight_checkins FOR EACH ROW EXECUTE FUNCTION checkin_limits();
