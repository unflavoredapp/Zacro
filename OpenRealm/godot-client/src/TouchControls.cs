using Godot;

/// <summary>
/// Twin-stick mobile controls: left = move, right = aim+fire.
/// Visible on touch devices / narrow viewports; hidden on desktop.
/// </summary>
public partial class TouchControls : CanvasLayer
{
	public Godot.Vector2 MoveVector { get; private set; } = Godot.Vector2.Zero;
	public Godot.Vector2 AimVector { get; private set; } = Godot.Vector2.Zero;
	public bool IsFiring { get; private set; }
	public bool PortalPressed { get; private set; }

	private Control _root = null!;
	private Joystick _move = null!;
	private Joystick _aim = null!;
	private Button _portalBtn = null!;
	private bool _forceShow;
	private bool _gameplayActive;

	public override void _Ready()
	{
		Layer = 80;
		Visible = false;
		_root = new Control();
		_root.SetAnchorsPreset(Control.LayoutPreset.FullRect);
		_root.MouseFilter = Control.MouseFilterEnum.Ignore;
		AddChild(_root);

		_move = new Joystick { Name = "MoveStick" };
		_move.SetAnchorsPreset(Control.LayoutPreset.BottomLeft);
		_move.OffsetLeft = 24;
		_move.OffsetTop = -200;
		_move.OffsetRight = 200;
		_move.OffsetBottom = -24;
		_root.AddChild(_move);

		_aim = new Joystick { Name = "AimStick", FireOnDrag = true };
		_aim.SetAnchorsPreset(Control.LayoutPreset.BottomRight);
		_aim.OffsetLeft = -200;
		_aim.OffsetTop = -200;
		_aim.OffsetRight = -24;
		_aim.OffsetBottom = -24;
		_root.AddChild(_aim);

		_portalBtn = new Button
		{
			Text = "ENTER",
			Visible = false,
		};
		_portalBtn.SetAnchorsPreset(Control.LayoutPreset.CenterBottom);
		_portalBtn.OffsetLeft = -60;
		_portalBtn.OffsetTop = -120;
		_portalBtn.OffsetRight = 60;
		_portalBtn.OffsetBottom = -70;
		_portalBtn.Pressed += () => PortalPressed = true;
		_root.AddChild(_portalBtn);

		_forceShow = OS.HasFeature("mobile") || OS.HasFeature("ios") || OS.HasFeature("android");
		UpdateVisibility();
		GetViewport().SizeChanged += UpdateVisibility;
	}

	public override void _Process(double delta)
	{
		MoveVector = _move.Value;
		AimVector = _aim.Value;
		IsFiring = _aim.IsActive && _aim.Value.LengthSquared() > 0.04f;
	}

	public void SetGameplayActive(bool active)
	{
		_gameplayActive = active;
		UpdateVisibility();
	}

	public void SetPortalHintVisible(bool visible) => _portalBtn.Visible = visible && Visible;

	public bool ConsumePortalPress()
	{
		if (!PortalPressed) return false;
		PortalPressed = false;
		return true;
	}

	private void UpdateVisibility()
	{
		var size = GetViewport().GetVisibleRect().Size;
		bool mobile = _forceShow || size.X <= 900 || DisplayServer.IsTouchscreenAvailable();
		bool show = _gameplayActive && mobile;
		Visible = show;
		_root.Visible = show;
	}

	private partial class Joystick : Control
	{
		public Godot.Vector2 Value { get; private set; } = Godot.Vector2.Zero;
		public bool IsActive { get; private set; }
		public bool FireOnDrag { get; set; }

		private int _finger = -1;
		private Godot.Vector2 _origin;
		private const float Radius = 70f;

		public override void _Ready()
		{
			MouseFilter = MouseFilterEnum.Stop;
			CustomMinimumSize = new Godot.Vector2(176, 176);
		}

		public override void _Draw()
		{
			var center = Size / 2f;
			DrawCircle(center, Radius, new Color(1, 1, 1, 0.12f));
			DrawArc(center, Radius, 0, Mathf.Tau, 48, new Color(1, 1, 1, 0.35f), 2);
			var knob = center + Value * (Radius * 0.7f);
			DrawCircle(knob, 28, new Color(1, 1, 1, IsActive ? 0.55f : 0.25f));
		}

		public override void _GuiInput(InputEvent @event)
		{
			if (@event is InputEventScreenTouch touch)
			{
				if (touch.Pressed && _finger < 0)
				{
					_finger = touch.Index;
					_origin = touch.Position;
					IsActive = true;
					UpdateValue(touch.Position);
					AcceptEvent();
				}
				else if (!touch.Pressed && touch.Index == _finger)
				{
					_finger = -1;
					IsActive = false;
					Value = Godot.Vector2.Zero;
					QueueRedraw();
					AcceptEvent();
				}
			}
			else if (@event is InputEventScreenDrag drag && drag.Index == _finger)
			{
				UpdateValue(drag.Position);
				AcceptEvent();
			}
			else if (@event is InputEventMouseButton mouse && mouse.ButtonIndex == MouseButton.Left)
			{
				// Editor / desktop touch emulation
				if (mouse.Pressed)
				{
					_finger = 0;
					_origin = mouse.Position;
					IsActive = true;
					UpdateValue(mouse.Position);
				}
				else
				{
					_finger = -1;
					IsActive = false;
					Value = Godot.Vector2.Zero;
					QueueRedraw();
				}
				AcceptEvent();
			}
			else if (@event is InputEventMouseMotion motion && _finger == 0 && Input.IsMouseButtonPressed(MouseButton.Left))
			{
				UpdateValue(motion.Position);
				AcceptEvent();
			}
		}

		private void UpdateValue(Godot.Vector2 localPos)
		{
			var center = Size / 2f;
			var delta = localPos - center;
			if (delta.Length() > Radius)
				delta = delta.Normalized() * Radius;
			Value = delta / Radius;
			QueueRedraw();
		}
	}
}
